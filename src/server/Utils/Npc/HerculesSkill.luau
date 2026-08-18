local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local HerculesSkill = {}

local Utils = ServerScriptService:WaitForChild("Utils")
local HpUtils = Utils:WaitForChild("HealthAndDamage")

local MonsterHealthController = require(HpUtils:WaitForChild("MonsterHealthController"))

local ASSET_FOLDER = "NpcAssets"
local LION_NAME = "Lion"
local SOUND_NAME = "Skill1_Sound"
local SPAWN_NAME = "LionSpawn"
local CONTAINER_NAME = "PlayerProjectiles"
local CACHE_NAME = "HerculesLionCache"
local CACHE_VERSION = 5

local ANCHORED = true
local SHOW_POPUP = true

local POPUP_MAX_DISTANCE = 280
local POPUP_MERGE_RADIUS = 14
local POPUP_BATCH_DELAY = 0.08
local POPUP_MAX_PER_FLUSH = 2
local POPUP_BUDGET = 4
local POPUP_MIN_DAMAGE = 1

local SPEED = 450
local PLAYER_SPEED_REDUCE = 30
local MIN_SPEED = 40

local PLAYER_LIFE_TIME = 1.5
local NPC_LIFE_TIME = 1.8

local HIT_RADIUS = 8
local UP_REACH = 40
local DOWN_REACH = 400
local SPAWN_FORWARD = 2.5
local MAX_ALIVE = 3
local MIN_AXIS = 0.05

local LION_SCALE = 0.16
local NPC_LION_SCALE = 1.35
local BASE_ROOT_HEIGHT = 2
local SCALE_MIN = 0.05
local SCALE_MAX = 8
local SCALE_EPSILON = 0.01

local FLY_HEIGHT = 1

local POPUP_MAX_DISTANCE_SQ = POPUP_MAX_DISTANCE * POPUP_MAX_DISTANCE
local POPUP_MERGE_RADIUS_SQ = POPUP_MERGE_RADIUS * POPUP_MERGE_RADIUS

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
local AliveByChar = setmetatable({}, { __mode = "k" })
local Cache = setmetatable({}, { __mode = "k" })
local Container = nil
local CacheFolder = nil
local NpcFolder = nil
local Started = false

local SpawnDmgEffect = nil
local PlayHitSound = nil
local EffectsRequested = false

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
	if not folder then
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

	if folder and folder:GetAttribute("Version") ~= CACHE_VERSION then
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

local function GetTemplate(): (Instance?, boolean)
	local folder = ServerStorage:FindFirstChild(ASSET_FOLDER)
	if not folder then
		return nil, false
	end

	local lion = folder:FindFirstChild(LION_NAME)
	if not lion then
		return nil, false
	end

	if lion:IsA("BasePart") then
		return lion, false
	end

	if lion:IsA("Model") then
		if not lion.PrimaryPart then
			local part = lion:FindFirstChildWhichIsA("BasePart", true)
			if not part then
				return nil, false
			end
			lion.PrimaryPart = part
		end
		return lion, true
	end

	return nil, false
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

	for _, item in part:GetChildren() do
		if item:IsA("Attachment") then
			item.Position = item.Position * scale
		elseif item:IsA("ParticleEmitter") then
			item.Size = NumberSequence.new(1 * scale)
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

		for _, item in instance:GetDescendants() do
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
	for _, item in instance:GetDescendants() do
		if MOVERS[item.ClassName] then
			item:Destroy()
		end
	end

	if instance:IsA("BasePart") then
		LockPart(instance)
	end

	for _, item in instance:GetDescendants() do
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

	for _, item in instance:GetDescendants() do
		if item:IsA("BasePart") then
			item.AssemblyLinearVelocity = Vector3.zero
			item.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

local function PlaySpawnSound(instance: Instance)
	local sound = instance:FindFirstChild(SOUND_NAME, true)
	if not sound or not sound:IsA("Sound") then
		return
	end

	sound.Looped = false
	sound.PlayOnRemove = false

	pcall(function()
		sound:Stop()
		sound.TimePosition = 0
		sound:Play()
	end)
end

local function GetRoot(char: Model): BasePart?
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function DistanceSq(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return (dx * dx) + (dy * dy) + (dz * dz)
end

local function IsVisible(entry, position: Vector3): boolean
	local owner = entry.player

	if owner and owner.Parent then
		local char = owner.Character
		local root = char and GetRoot(char)
		if root and DistanceSq(root.Position, position) <= POPUP_MAX_DISTANCE_SQ then
			return true
		end
	end

	for _, listener in Players:GetPlayers() do
		if listener == owner then continue end
		if not listener.Parent then continue end

		local char = listener.Character
		local root = char and GetRoot(char)
		if root and DistanceSq(root.Position, position) <= POPUP_MAX_DISTANCE_SQ then
			return true
		end
	end

	return false
end

local function GetScale(char: Model, isPlayer: boolean): number
	local root = GetRoot(char)
	local height = root and root.Size.Y or BASE_ROOT_HEIGHT
	if height <= 0 then
		height = BASE_ROOT_HEIGHT
	end

	local ratio = isPlayer and LION_SCALE or NPC_LION_SCALE
	return math.clamp((height / BASE_ROOT_HEIGHT) * ratio, SCALE_MIN, SCALE_MAX)
end

local function BuildCache(char: Model, scale: number)
	local template, isModel = GetTemplate()
	if not template then
		return nil
	end

	local clone = template:Clone()
	clone.Name = LION_NAME

	ApplyScale(clone, isModel, scale)
	LockProjectile(clone)

	clone.Parent = GetCacheFolder()

	local entry = {
		scale = scale,
		isModel = isModel,
		instance = clone,
	}

	Cache[char] = entry
	return entry
end

local function GetCached(char: Model, isPlayer: boolean)
	local scale = GetScale(char, isPlayer)
	local entry = Cache[char]

	if entry and entry.instance and entry.instance.Parent and math.abs(entry.scale - scale) <= SCALE_EPSILON then
		return entry
	end

	if entry and entry.instance then
		entry.instance:Destroy()
	end

	Cache[char] = nil
	return BuildCache(char, scale)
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

	for _, hit in pending do
		if not IsVisible(entry, hit.pos) then
			continue
		end

		local target = nil
		local bestSq = POPUP_MERGE_RADIUS_SQ

		for _, group in groups do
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

		for _, group in groups do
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

	for _, group in groups do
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

local function Release(entry, index: number)
	pcall(FinishPopups, entry)

	local char = entry.char
	if char then
		local count = AliveByChar[char]
		if count then
			count -= 1
			if count <= 0 then
				AliveByChar[char] = nil
			else
				AliveByChar[char] = count
			end
		end
	end

	if entry.instance and entry.instance.Parent then
		entry.instance:Destroy()
	end

	local last = #Projectiles
	Projectiles[index] = Projectiles[last]
	Projectiles[last] = nil
end

local function StepProjectile(entry, dt: number, now: number): boolean
	local instance = entry.instance
	if not instance or not instance.Parent then
		return false
	end

	if now >= entry.expire then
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

		for _, model in folder:GetChildren() do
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

local function StartStep()
	if Started then
		return
	end
	Started = true

	RunService.Heartbeat:Connect(function(dt)
		if #Projectiles == 0 then
			return
		end

		local now = os.clock()

		for index = #Projectiles, 1, -1 do
			local entry = Projectiles[index]
			local ok, alive = pcall(StepProjectile, entry, dt, now)
			if not ok or not alive then
				Release(entry, index)
			end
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

local function GetOrigin(char: Model): (Vector3?, CFrame?)
	local root = GetRoot(char)
	if not root then
		return nil, nil
	end

	local spawn = char:FindFirstChild(SPAWN_NAME, true)
	if spawn and spawn:IsA("Attachment") then
		return Vector3.new(spawn.WorldPosition.X, root.Position.Y, spawn.WorldPosition.Z), root.CFrame
	end

	return root.Position, root.CFrame
end

function HerculesSkill.Prepare(char: Model?, isPlayer: boolean?): boolean
	if not char or not char.Parent then
		return false
	end

	LoadEffects()

	return GetCached(char, isPlayer == true) ~= nil
end

function HerculesSkill.Clear(char: Model?)
	if not char then
		return
	end

	local entry = Cache[char]
	if entry and entry.instance then
		entry.instance:Destroy()
	end

	Cache[char] = nil
end

function HerculesSkill.Fire(char: Model, plr: Player?, damage: number, aim: Vector3?): boolean
	if not char or not char.Parent then
		return false
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end

	local alive = AliveByChar[char] or 0
	if alive >= MAX_ALIVE then
		return false
	end

	local originPos, originCF = GetOrigin(char)
	if not originPos or not originCF then
		return false
	end

	LoadEffects()

	local isPlayer = plr ~= nil
	local cached = GetCached(char, isPlayer)
	if not cached then
		return false
	end

	local root = GetRoot(char)
	local rootHeight = root and root.Size.Y or BASE_ROOT_HEIGHT
	local heightFactor = rootHeight / BASE_ROOT_HEIGHT

	local scale = cached.scale
	local direction = FlattenDirection(aim, originCF)
	local rotation = CFrame.lookAt(Vector3.zero, direction)

	local clone = cached.instance:Clone()
	clone.Parent = GetContainer()

	local spawnPos = originPos
		+ (direction * SPAWN_FORWARD * math.max(heightFactor, 1))
		+ Vector3.new(0, FLY_HEIGHT * heightFactor, 0)

	local speed = SPEED * math.max(scale, 1)
	local lifeTime = NPC_LIFE_TIME

	if isPlayer then
		speed = math.max(speed - PLAYER_SPEED_REDUCE, MIN_SPEED)
		lifeTime = PLAYER_LIFE_TIME
	end

	local reachScale = math.max(scale, 1)

	local entry = {
		instance = clone,
		isModel = cached.isModel,
		char = char,
		player = plr,
		userId = plr and plr.UserId or nil,
		direction = direction,
		rotation = rotation,
		speed = speed,
		radius = HIT_RADIUS * math.max(heightFactor, 1),
		upReach = UP_REACH * reachScale,
		downReach = DOWN_REACH * reachScale,
		damage = damage,
		flyY = spawnPos.Y,
		hitList = {},
		pending = {},
		popupBudget = POPUP_BUDGET,
		overflow = 0,
		overflowPos = nil,
		overflowModel = nil,
		lastFlush = os.clock(),
		expire = os.clock() + lifeTime,
	}

	SetPivot(entry, CFrame.new(spawnPos) * rotation)
	FreezeMotion(clone)
	PlaySpawnSound(clone)

	table.insert(Projectiles, entry)
	AliveByChar[char] = alive + 1

	task.delay(lifeTime + 0.05, function()
		if clone and clone.Parent then
			clone:Destroy()
		end
	end)

	StartStep()
	return true
end

return HerculesSkill