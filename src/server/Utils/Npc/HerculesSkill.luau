local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local HerculesSkill = {}

local Utils = ServerScriptService:WaitForChild("Utils")
local HpUtils = Utils:WaitForChild("HealthAndDamage")

local MonsterHealthController = require(HpUtils:WaitForChild("MonsterHealthController"))

local ASSET_FOLDER = "NpcAssets"
local CONTAINER_NAME = "HerculesLions"
local CACHE_NAME = "HerculesLionCache"
local CACHE_VERSION = 15

local DEFAULT_PROFILE = "Hercules"

local PROFILES = {
	Hercules = {
		Asset = "Lion",
		Sound = "Skill1_Sound",
		Spawn = "LionSpawn",
		PlayerRatio = 0.62,
		NpcRatio = 1.6,
	},
	Ares = {
		Asset = "Orb",
		Sound = "Skill2_Sound",
		Spawn = "OrbSpawn",
		PlayerRatio = 0.5,
		NpcRatio = 1.4,
	},
	Poseidon = {
		Asset = "Poseidon",
		Sound = "Skill3_Sound",
		Spawn = "PoseidonSpawn",
		PlayerRatio = 0.7,
		NpcRatio = 1.5,
	},
}

local ANCHORED = true
local SHOW_POPUP = true

local POPUP_MAX_DISTANCE_BASE = 320
local POPUP_DISTANCE_PER_HEIGHT = 30
local POPUP_MERGE_RATIO = 2.2
local POPUP_MERGE_MIN = 12
local POPUP_BATCH_DELAY = 0.07
local POPUP_MAX_PER_FLUSH = 3
local POPUP_BUDGET = 6
local POPUP_MIN_DAMAGE = 1

local TRAVEL_HEIGHTS = 12
local MIN_SPEED = 40
local MAX_SPEED = 6000
local PLAYER_SPEED_MULT = 0.95

local PLAYER_LIFE_TIME = 1.5
local NPC_LIFE_TIME = 1.8

local DEFAULT_HEIGHT = 5
local SCALE_MIN = 0.02
local SCALE_MAX = 12
local SCALE_EPSILON = 0.01
local MIN_AXIS = 0.05

local EMITTER_SCALE_MIN = 0.5
local EMITTER_SCALE_MAX = 8
local EMITTER_SIZE_LIMIT = 2000
local EMITTER_SCALE_SPEED = true

local SOUND_ROLLOFF_MIN_BASE = 18
local SOUND_ROLLOFF_MAX_BASE = 900
local SOUND_ROLLOFF_PER_HEIGHT = 40
local SOUND_ROLLOFF_MAX_LIMIT = 20000
local SOUND_MIN_VOLUME = 0.45

local FLY_HEIGHT_RATIO = 0.1
local SPAWN_FORWARD_RATIO = 0.12
local HIT_RADIUS_RATIO = 1.1
local MIN_HIT_RADIUS = 5
local MAX_HIT_RADIUS = 60
local UP_REACH_BASE = 20
local UP_REACH_RATIO = 6
local DOWN_REACH_BASE = 400
local DOWN_REACH_RATIO = 30
local MAX_ALIVE = 3

local SWEEP_INTERVAL = 1
local PREPARE_THROTTLE = 0.15
local MAX_PROJECTILES = 60

local MOVERS = {
	BodyVelocity = true,
	BodyForce = true,
	BodyGyro = true,
	BodyThrust = true,
	BodyPosition = true,
	RocketPropulsion = true,
	LinearVelocity = true,
	AngularVelocity = true,
	AlignPosition = true,
	AlignOrientation = true,
	VectorForce = true,
	Torque = true,
}

local DEFAULT_FORWARD = Vector3.new(0, 0, -1)

local Projectiles = {}
local Live = setmetatable({}, { __mode = "k" })
local CacheLive = setmetatable({}, { __mode = "k" })
local Cache = setmetatable({}, { __mode = "k" })
local Building = setmetatable({}, { __mode = "k" })
local LastPrepare = setmetatable({}, { __mode = "k" })

local Container = nil
local CacheFolder = nil
local NpcFolder = nil
local StepConnection = nil
local HooksReady = false
local SweepClock = 0

local SpawnDmgEffect = nil
local PlayHitSound = nil
local EffectsRequested = false

local StartStep

local function GetProfile(name: any)
	if type(name) == "string" and PROFILES[name] then
		return PROFILES[name], name
	end
	return PROFILES[DEFAULT_PROFILE], DEFAULT_PROFILE
end

local function LoadEffects()
	if EffectsRequested or not SHOW_POPUP then
		return
	end
	EffectsRequested = true

	task.spawn(function()
		local punches = Utils:FindFirstChild("Punches")
		if not punches then
			return
		end

		local dmgModule = punches:FindFirstChild("SpawnDmgEffect")
		if dmgModule and dmgModule:IsA("ModuleScript") then
			local ok, result = pcall(require, dmgModule)
			if ok and type(result) == "function" then
				SpawnDmgEffect = result
			end
		end

		local soundModule = punches:FindFirstChild("PlayHitSound")
		if soundModule and soundModule:IsA("ModuleScript") then
			local ok, result = pcall(require, soundModule)
			if ok and type(result) == "function" then
				PlayHitSound = result
			end
		end
	end)
end

local function GetContainer(): Folder
	if Container and Container.Parent then
		return Container
	end

	local folder = workspace:FindFirstChild(CONTAINER_NAME)

	if folder and not folder:IsA("Folder") then
		folder:Destroy()
		folder = nil
	end

	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if not Live[child] then
				child:Destroy()
			end
		end
	else
		folder = Instance.new("Folder")
		folder.Name = CONTAINER_NAME
		folder.Parent = workspace
	end

	Container = folder
	return folder
end

local function GetCacheFolder(): Folder
	if CacheFolder and CacheFolder.Parent then
		return CacheFolder
	end

	local folder = ServerStorage:FindFirstChild(CACHE_NAME)

	if folder and (not folder:IsA("Folder") or folder:GetAttribute("Version") ~= CACHE_VERSION) then
		folder:Destroy()
		folder = nil
	end

	if not folder then
		folder = Instance.new("Folder")
		folder.Name = CACHE_NAME
		folder:SetAttribute("Version", CACHE_VERSION)
		folder.Parent = ServerStorage
	end

	CacheFolder = folder
	return folder
end

local function GetNpcFolder(): Instance?
	if NpcFolder and NpcFolder.Parent then
		return NpcFolder
	end

	NpcFolder = workspace:FindFirstChild("NPC")
	return NpcFolder
end

local function GetTemplate(profile): (Instance?, boolean)
	local folder = ServerStorage:FindFirstChild(ASSET_FOLDER)
	if not folder then
		return nil, false
	end

	local asset = folder:FindFirstChild(profile.Asset)
	if not asset then
		return nil, false
	end

	if asset:IsA("BasePart") then
		return asset, false
	end

	if asset:IsA("Model") then
		if not asset.PrimaryPart then
			local part = asset:FindFirstChildWhichIsA("BasePart", true)
			if not part then
				return nil, false
			end
			asset.PrimaryPart = part
		end
		return asset, true
	end

	return nil, false
end

local function GetInstanceHeight(instance: Instance, isModel: boolean): number
	if isModel and instance:IsA("Model") then
		local ok, size = pcall(function()
			return instance:GetExtentsSize()
		end)
		if ok and size and size.Y > 0 then
			return size.Y
		end
		return DEFAULT_HEIGHT
	end

	if instance:IsA("BasePart") and instance.Size.Y > 0 then
		return instance.Size.Y
	end

	return DEFAULT_HEIGHT
end

local function SafeSize(size: Vector3): Vector3
	return Vector3.new(
		math.max(size.X, MIN_AXIS),
		math.max(size.Y, MIN_AXIS),
		math.max(size.Z, MIN_AXIS)
	)
end

local function ScalePart(part: BasePart, scale: number)
	part.Size = SafeSize(part.Size * scale)

	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	if mesh then
		mesh.Scale = mesh.Scale * scale
	end

	for _, item in ipairs(part:GetChildren()) do
		if item:IsA("Attachment") then
			item.Position = item.Position * scale
		end
	end
end

local function ApplyScale(instance: Instance, isModel: boolean, scale: number)
	if math.abs(scale - 1) <= 0.001 then
		return
	end

	if isModel and instance:IsA("Model") then
		local ok = pcall(function()
			instance:ScaleTo(instance:GetScale() * scale)
		end)

		if ok then
			return
		end

		for _, item in ipairs(instance:GetDescendants()) do
			if item:IsA("BasePart") then
				ScalePart(item, scale)
			end
		end
		return
	end

	if instance:IsA("BasePart") then
		ScalePart(instance, scale)
	end
end

local function ScaleNumberSequence(sequence: NumberSequence, factor: number): NumberSequence
	local keys = {}

	for index, key in ipairs(sequence.Keypoints) do
		keys[index] = NumberSequenceKeypoint.new(
			key.Time,
			math.clamp(key.Value * factor, 0, EMITTER_SIZE_LIMIT),
			math.clamp(key.Envelope * factor, 0, EMITTER_SIZE_LIMIT)
		)
	end

	if #keys < 2 then
		return sequence
	end

	local ok, result = pcall(function()
		return NumberSequence.new(keys)
	end)

	if ok and result then
		return result
	end

	return sequence
end

local function ScaleNumberRange(range: NumberRange, factor: number): NumberRange
	local ok, result = pcall(function()
		return NumberRange.new(range.Min * factor, range.Max * factor)
	end)

	if ok and result then
		return result
	end

	return range
end

local function PrepareEmitters(instance: Instance, scale: number)
	local factor = math.clamp(scale, EMITTER_SCALE_MIN, EMITTER_SCALE_MAX)
	local needsScale = math.abs(factor - 1) > 0.01

	for _, item in ipairs(instance:GetDescendants()) do
		if not item:IsA("ParticleEmitter") then
			continue
		end

		item.Enabled = true

		if not needsScale then
			continue
		end

		pcall(function()
			item.Size = ScaleNumberSequence(item.Size, factor)
		end)

		if EMITTER_SCALE_SPEED then
			pcall(function()
				item.Speed = ScaleNumberRange(item.Speed, factor)
			end)

			pcall(function()
				item.Acceleration = item.Acceleration * factor
			end)
		end
	end
end

local function RemoveSounds(instance: Instance)
	for _, item in ipairs(instance:GetDescendants()) do
		if item:IsA("Sound") then
			item:Destroy()
		end
	end
end

local function LockPart(part: BasePart)
	part.Anchored = ANCHORED
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CastShadow = false
	part.AssemblyLinearVelocity = Vector3.zero
	part.AssemblyAngularVelocity = Vector3.zero
end

local function LockProjectile(instance: Instance)
	for _, item in ipairs(instance:GetDescendants()) do
		if MOVERS[item.ClassName] then
			item:Destroy()
		end
	end

	if instance:IsA("BasePart") then
		LockPart(instance)
	end

	for _, item in ipairs(instance:GetDescendants()) do
		if item:IsA("BasePart") then
			LockPart(item)
		end
	end
end

local function FreezeMotion(instance: Instance)
	if ANCHORED then
		return
	end

	if instance:IsA("BasePart") then
		instance.AssemblyLinearVelocity = Vector3.zero
		instance.AssemblyAngularVelocity = Vector3.zero
		return
	end

	for _, item in ipairs(instance:GetDescendants()) do
		if item:IsA("BasePart") then
			item.AssemblyLinearVelocity = Vector3.zero
			item.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

local function GetSoundSource(profile): Sound?
	local template = GetTemplate(profile)
	if not template then
		return nil
	end

	local named = template:FindFirstChild(profile.Sound, true)
	if named and named:IsA("Sound") then
		return named
	end

	local any = template:FindFirstChildWhichIsA("Sound", true)
	if any and any:IsA("Sound") then
		return any
	end

	return nil
end

local function PlaySkillSound(profile, position: Vector3, height: number)
	local source = GetSoundSource(profile)
	if not source then
		return
	end

	local part = Instance.new("Part")
	part.Name = "SkillSound"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Parent = GetContainer()

	Live[part] = true

	local sound = source:Clone()
	sound.Looped = false
	sound.PlayOnRemove = false
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = math.max(SOUND_ROLLOFF_MIN_BASE, height * 2)
	sound.RollOffMaxDistance = math.clamp(
		math.max(SOUND_ROLLOFF_MAX_BASE, height * SOUND_ROLLOFF_PER_HEIGHT),
		SOUND_ROLLOFF_MAX_BASE,
		SOUND_ROLLOFF_MAX_LIMIT
	)

	if sound.Volume < SOUND_MIN_VOLUME then
		sound.Volume = SOUND_MIN_VOLUME
	end

	sound.Parent = part
	sound:Play()

	Debris:AddItem(part, math.max(sound.TimeLength, 1) + 0.5)
end

local function GetRoot(char: Model): BasePart?
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function GetCharHeight(char: Model): number
	local ok, size = pcall(function()
		return char:GetExtentsSize()
	end)

	if ok and size and size.Y > 0.5 then
		return size.Y
	end

	local root = GetRoot(char)
	if root and root.Size.Y > 0 then
		return root.Size.Y * 2.5
	end

	return DEFAULT_HEIGHT
end

local function DistanceSq(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return (dx * dx) + (dy * dy) + (dz * dz)
end

local function IsVisible(entry, position: Vector3): boolean
	local limitSq = entry.popupDistanceSq
	local owner = entry.player

	if owner and owner.Parent then
		local char = owner.Character
		local root = char and GetRoot(char)
		if root and DistanceSq(root.Position, position) <= limitSq then
			return true
		end
	end

	for _, listener in ipairs(Players:GetPlayers()) do
		if listener == owner then continue end
		if not listener.Parent then continue end

		local char = listener.Character
		local root = char and GetRoot(char)
		if root and DistanceSq(root.Position, position) <= limitSq then
			return true
		end
	end

	return false
end

local function GetTargetScale(char: Model, isPlayer: boolean, templateHeight: number, profile): number
	local height = GetCharHeight(char)
	local ratio = isPlayer and profile.PlayerRatio or profile.NpcRatio
	local target = height * ratio

	if templateHeight <= 0 then
		templateHeight = DEFAULT_HEIGHT
	end

	return math.clamp(target / templateHeight, SCALE_MIN, SCALE_MAX)
end

local function GetSpeed(height: number, lifeTime: number, isPlayer: boolean): number
	local life = (lifeTime and lifeTime > 0) and lifeTime or 1.5
	local speed = (height * TRAVEL_HEIGHTS) / life

	if isPlayer then
		speed = speed * PLAYER_SPEED_MULT
	end

	return math.clamp(speed, MIN_SPEED, MAX_SPEED)
end

local function GetProfileCache(char: Model)
	local store = Cache[char]
	if not store then
		store = {}
		Cache[char] = store
	end
	return store
end

local function DropCacheEntry(char: Model, profileName: string)
	local store = Cache[char]
	if not store then
		return
	end

	local entry = store[profileName]
	if entry and entry.instance then
		CacheLive[entry.instance] = nil
		if entry.instance.Parent then
			entry.instance:Destroy()
		end
	end

	store[profileName] = nil
end

local function BuildCache(char: Model, isPlayer: boolean, profileName: string, profile)
	local flags = Building[char]
	if not flags then
		flags = {}
		Building[char] = flags
	end

	if flags[profileName] then
		return GetProfileCache(char)[profileName]
	end

	flags[profileName] = true

	local template, isModel = GetTemplate(profile)
	if not template then
		flags[profileName] = nil
		return nil
	end

	local templateHeight = GetInstanceHeight(template, isModel)
	local scale = GetTargetScale(char, isPlayer, templateHeight, profile)

	local ok, clone = pcall(function()
		return template:Clone()
	end)

	if not ok or not clone then
		flags[profileName] = nil
		return nil
	end

	clone.Name = profile.Asset

	ApplyScale(clone, isModel, scale)
	LockProjectile(clone)
	RemoveSounds(clone)
	PrepareEmitters(clone, scale)

	clone.Parent = GetCacheFolder()
	CacheLive[clone] = true

	DropCacheEntry(char, profileName)

	local entry = {
		scale = scale,
		isModel = isModel,
		instance = clone,
	}

	GetProfileCache(char)[profileName] = entry
	flags[profileName] = nil

	return entry
end

local function GetCached(char: Model, isPlayer: boolean, profileName: string, profile)
	local template, isModel = GetTemplate(profile)
	if not template then
		return nil
	end

	local templateHeight = GetInstanceHeight(template, isModel)
	local scale = GetTargetScale(char, isPlayer, templateHeight, profile)

	local folder = GetCacheFolder()
	local store = GetProfileCache(char)
	local entry = store[profileName]

	if entry and entry.instance and entry.instance.Parent == folder and math.abs(entry.scale - scale) <= SCALE_EPSILON then
		return entry
	end

	DropCacheEntry(char, profileName)
	return BuildCache(char, isPlayer, profileName, profile)
end

local function CountAlive(char: Model, profileName: string): number
	local count = 0

	for _, entry in ipairs(Projectiles) do
		if entry.char == char and entry.profile == profileName then
			count += 1
		end
	end

	return count
end

local function DamageNpc(model: Model, damage: number, userId: number?): boolean
	local hpData = MonsterHealthController.Get(model)
	if not hpData or hpData:IsDead() then
		return false
	end

	if userId then
		model:SetAttribute("KilledBy", userId)
	end

	return hpData:TakeDamage(damage)
end

local function SpawnPopup(entry, model: Model, position: Vector3, damage: number): boolean
	if not SHOW_POPUP or not SpawnDmgEffect then
		return false
	end

	if damage < POPUP_MIN_DAMAGE then
		return false
	end

	if model:GetAttribute("unkill") then
		return false
	end

	pcall(SpawnDmgEffect, entry.player or entry.char, damage, position, model)
	return true
end

local function QueuePopup(entry, model: Model, position: Vector3, damage: number)
	if not SHOW_POPUP then
		return
	end

	local pending = entry.pending
	pending[#pending + 1] = { model = model, pos = position, damage = damage }
end

local function FlushPopups(entry)
	local pending = entry.pending
	if #pending == 0 then
		return
	end

	entry.pending = {}
	entry.lastFlush = os.clock()

	if not SHOW_POPUP or not SpawnDmgEffect then
		return
	end

	local groups = {}
	local mergeSq = entry.mergeRadiusSq

	for _, hit in ipairs(pending) do
		if not IsVisible(entry, hit.pos) then
			continue
		end

		local target = nil
		local bestSq = mergeSq

		for _, group in ipairs(groups) do
			local distSq = DistanceSq(group.pos, hit.pos)
			if distSq <= bestSq then
				bestSq = distSq
				target = group
			end
		end

		if not target and #groups < POPUP_MAX_PER_FLUSH and entry.popupBudget > 0 then
			target = { pos = hit.pos, model = hit.model, damage = 0 }
			entry.popupBudget -= 1
			groups[#groups + 1] = target
		end

		if target then
			target.damage += hit.damage
			continue
		end

		local closest = nil
		local closestSq = math.huge

		for _, group in ipairs(groups) do
			local distSq = DistanceSq(group.pos, hit.pos)
			if distSq < closestSq then
				closestSq = distSq
				closest = group
			end
		end

		if closest then
			closest.damage += hit.damage
		else
			entry.overflow += hit.damage
			entry.overflowPos = hit.pos
			entry.overflowModel = hit.model
		end
	end

	local shownAt = nil

	for _, group in ipairs(groups) do
		if SpawnPopup(entry, group.model, group.pos, group.damage) then
			shownAt = group.pos
		end
	end

	if shownAt and entry.player and PlayHitSound then
		pcall(PlayHitSound, entry.player, shownAt)
	end
end

local function FinishPopups(entry)
	FlushPopups(entry)

	if not SHOW_POPUP or not SpawnDmgEffect then
		return
	end

	local total = entry.overflow
	local model = entry.overflowModel
	local position = entry.overflowPos

	entry.overflow = 0
	entry.overflowModel = nil
	entry.overflowPos = nil

	if total < POPUP_MIN_DAMAGE or not model or not position then
		return
	end

	if not IsVisible(entry, position) then
		return
	end

	SpawnPopup(entry, model, position, total)
end

local function GetPivot(entry): CFrame
	if entry.isModel then
		return entry.instance:GetPivot()
	end
	return entry.instance.CFrame
end

local function SetPivot(entry, cf: CFrame)
	if entry.isModel then
		entry.instance:PivotTo(cf)
	else
		entry.instance.CFrame = cf
	end
end

local function Release(entry, index: number?)
	if entry.released then
		return
	end
	entry.released = true

	pcall(FinishPopups, entry)

	if entry.instance then
		Live[entry.instance] = nil
		if entry.instance.Parent then
			entry.instance:Destroy()
		end
	end

	if index and Projectiles[index] == entry then
		table.remove(Projectiles, index)
		return
	end

	local found = table.find(Projectiles, entry)
	if found then
		table.remove(Projectiles, found)
	end
end

local function ReleaseByChar(char, profileName: string?)
	for index = #Projectiles, 1, -1 do
		local entry = Projectiles[index]
		if entry.char == char and (not profileName or entry.profile == profileName) then
			Release(entry, index)
		end
	end
end

local function ReleaseByPlayer(plr)
	for index = #Projectiles, 1, -1 do
		local entry = Projectiles[index]
		if entry.player == plr then
			Release(entry, index)
		end
	end
end

local function Sweep()
	if Container and not Container.Parent then
		Container = nil
	end

	if CacheFolder and not CacheFolder.Parent then
		CacheFolder = nil
	end

	local folder = workspace:FindFirstChild(CONTAINER_NAME)
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if not Live[child] then
				child:Destroy()
			end
		end
	end

	local cache = ServerStorage:FindFirstChild(CACHE_NAME)
	if cache then
		for _, child in ipairs(cache:GetChildren()) do
			if not CacheLive[child] then
				child:Destroy()
			end
		end
	end
end

local function StepProjectile(entry, dt: number, now: number): boolean
	local instance = entry.instance
	if not instance or not instance.Parent then
		return false
	end

	if now >= entry.expire then
		return false
	end

	local char = entry.char
	if not char or not char.Parent then
		return false
	end

	if entry.player and not entry.player.Parent then
		return false
	end

	local fromPos = GetPivot(entry).Position
	local travel = entry.speed * dt

	local toPos = Vector3.new(
		fromPos.X + (entry.direction.X * travel),
		entry.flyY,
		fromPos.Z + (entry.direction.Z * travel)
	)

	SetPivot(entry, CFrame.new(toPos) * entry.rotation)
	FreezeMotion(instance)

	local folder = GetNpcFolder()

	if folder then
		local dir = entry.direction
		local segLength = math.max(travel, 0.001)
		local yMin = entry.flyY - entry.downReach
		local yMax = entry.flyY + entry.upReach

		for _, model in ipairs(folder:GetChildren()) do
			if not model:IsA("Model") then continue end
			if entry.hitList[model] then continue end
			if model:GetAttribute("CantDmg") then continue end

			local hum = model:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then continue end

			local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
			if not root or not root:IsA("BasePart") then continue end

			local pos = root.Position
			if pos.Y < yMin or pos.Y > yMax then continue end

			local relX = pos.X - fromPos.X
			local relZ = pos.Z - fromPos.Z
			local along = math.clamp((relX * dir.X) + (relZ * dir.Z), 0, segLength)

			local offX = pos.X - (fromPos.X + (dir.X * along))
			local offZ = pos.Z - (fromPos.Z + (dir.Z * along))

			local victimRadius = math.max(math.max(root.Size.X, root.Size.Z) / 2, 0.5)
			local limit = entry.radius + victimRadius

			if ((offX * offX) + (offZ * offZ)) > (limit * limit) then continue end

			entry.hitList[model] = true

			if DamageNpc(model, entry.damage, entry.userId) then
				QueuePopup(entry, model, pos, entry.damage)
			end
		end
	end

	if #entry.pending > 0 and (now - entry.lastFlush) >= POPUP_BATCH_DELAY then
		FlushPopups(entry)
	end

	return true
end

local function BindPlayer(plr: Player)
	plr.CharacterRemoving:Connect(function(char)
		ReleaseByChar(char)

		local store = Cache[char]
		if store then
			for name in pairs(store) do
				DropCacheEntry(char, name)
			end
		end

		Cache[char] = nil
		Building[char] = nil
		LastPrepare[char] = nil
	end)
end

local function SetupHooks()
	if HooksReady then
		return
	end
	HooksReady = true

	Players.PlayerRemoving:Connect(function(plr)
		ReleaseByPlayer(plr)
	end)

	Players.PlayerAdded:Connect(BindPlayer)

	for _, plr in ipairs(Players:GetPlayers()) do
		BindPlayer(plr)
	end
end

StartStep = function()
	SetupHooks()

	if StepConnection and StepConnection.Connected then
		return
	end

	StepConnection = RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()

		for index = #Projectiles, 1, -1 do
			local entry = Projectiles[index]
			local ok, alive = pcall(StepProjectile, entry, dt, now)
			if not ok or not alive then
				Release(entry, index)
			end
		end

		SweepClock += dt
		if SweepClock >= SWEEP_INTERVAL then
			SweepClock = 0
			pcall(Sweep)
		end
	end)
end

local function FlattenDirection(value: Vector3?, fallback: CFrame): Vector3
	local source = value

	if typeof(source) ~= "Vector3" then
		source = fallback.LookVector
	end

	local flat = Vector3.new(source.X, 0, source.Z)
	if flat.Magnitude ~= flat.Magnitude or flat.Magnitude < 0.001 then
		flat = Vector3.new(fallback.LookVector.X, 0, fallback.LookVector.Z)
	end

	if flat.Magnitude < 0.001 then
		return DEFAULT_FORWARD
	end

	return flat.Unit
end

local function GetOrigin(char: Model, profile): (Vector3?, CFrame?)
	local root = GetRoot(char)
	if not root then
		return nil, nil
	end

	local spawn = char:FindFirstChild(profile.Spawn, true)
	if spawn and spawn:IsA("Attachment") and spawn:IsDescendantOf(char) then
		return spawn.WorldPosition, root.CFrame
	end

	return root.Position, root.CFrame
end

function HerculesSkill.Prepare(char: Model?, isPlayer: boolean?, profileName: string?): boolean
	if not char or not char.Parent then
		return false
	end

	LoadEffects()
	StartStep()

	local profile, name = GetProfile(profileName)

	local stamps = LastPrepare[char]
	if not stamps then
		stamps = {}
		LastPrepare[char] = stamps
	end

	local now = os.clock()
	local last = stamps[name]

	if last and (now - last) < PREPARE_THROTTLE then
		local store = Cache[char]
		local entry = store and store[name]
		if entry and entry.instance and entry.instance.Parent then
			return true
		end
	end

	stamps[name] = now

	return GetCached(char, isPlayer == true, name, profile) ~= nil
end

function HerculesSkill.Clear(char: Model?, profileName: string?)
	if not char then
		return
	end

	if profileName then
		DropCacheEntry(char, profileName)
		return
	end

	local store = Cache[char]
	if store then
		for name in pairs(store) do
			DropCacheEntry(char, name)
		end
	end

	Cache[char] = nil
	Building[char] = nil
	LastPrepare[char] = nil
end

function HerculesSkill.ClearAll(char: Model?, profileName: string?)
	if not char then
		return
	end

	ReleaseByChar(char, profileName)
	HerculesSkill.Clear(char, profileName)
end

function HerculesSkill.CountAlive(char: Model?, profileName: string?): number
	if not char then
		return 0
	end

	local _, name = GetProfile(profileName)
	return CountAlive(char, name)
end

function HerculesSkill.Fire(char: Model, plr: Player?, damage: number, aim: Vector3?, profileName: string?): boolean
	if not char or not char.Parent then
		return false
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end

	local profile, name = GetProfile(profileName)

	if #Projectiles >= MAX_PROJECTILES then
		return false
	end

	if CountAlive(char, name) >= MAX_ALIVE then
		return false
	end

	local originPos, originCF = GetOrigin(char, profile)
	if not originPos or not originCF then
		return false
	end

	LoadEffects()
	StartStep()

	local isPlayer = plr ~= nil
	local cached = GetCached(char, isPlayer, name, profile)
	if not cached or not cached.instance or not cached.instance.Parent then
		return false
	end

	local height = GetCharHeight(char)
	local direction = FlattenDirection(aim, originCF)
	local rotation = CFrame.lookAt(Vector3.zero, direction)

	local lifeTime = isPlayer and PLAYER_LIFE_TIME or NPC_LIFE_TIME

	local ok, clone = pcall(function()
		return cached.instance:Clone()
	end)

	if not ok or not clone then
		return false
	end

	clone.Parent = GetContainer()
	Live[clone] = true
	Debris:AddItem(clone, lifeTime + 0.15)

	local spawnPos = originPos
		+ (direction * height * SPAWN_FORWARD_RATIO)
		+ Vector3.new(0, height * FLY_HEIGHT_RATIO, 0)

	local popupDistance = POPUP_MAX_DISTANCE_BASE + (height * POPUP_DISTANCE_PER_HEIGHT)
	local mergeRadius = math.max(POPUP_MERGE_MIN, height * POPUP_MERGE_RATIO)

	local entry = {
		instance = clone,
		isModel = cached.isModel,
		profile = name,
		char = char,
		player = plr,
		userId = plr and plr.UserId or nil,
		direction = direction,
		rotation = rotation,
		speed = GetSpeed(height, lifeTime, isPlayer),
		radius = math.clamp(height * HIT_RADIUS_RATIO, MIN_HIT_RADIUS, MAX_HIT_RADIUS),
		upReach = UP_REACH_BASE + (height * UP_REACH_RATIO),
		downReach = math.max(DOWN_REACH_BASE, height * DOWN_REACH_RATIO),
		damage = damage,
		flyY = spawnPos.Y,
		hitList = {},
		pending = {},
		popupBudget = POPUP_BUDGET,
		popupDistanceSq = popupDistance * popupDistance,
		mergeRadiusSq = mergeRadius * mergeRadius,
		overflow = 0,
		overflowPos = nil,
		overflowModel = nil,
		released = false,
		lastFlush = os.clock(),
		expire = os.clock() + lifeTime,
	}

	table.insert(Projectiles, entry)

	local placed = pcall(function()
		SetPivot(entry, CFrame.new(spawnPos) * rotation)
		FreezeMotion(clone)
		PlaySkillSound(profile, spawnPos, height)
	end)

	if not placed then
		Release(entry, table.find(Projectiles, entry))
		return false
	end

	return true
end

StartStep()

return HerculesSkill