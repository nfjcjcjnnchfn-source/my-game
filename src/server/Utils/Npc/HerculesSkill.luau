local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local HerculesSkill = {}

local Utils = ServerScriptService:WaitForChild("Utils")
local NpcUtils = Utils:WaitForChild("Npc")
local HpUtils = Utils:WaitForChild("HealthAndDamage")

local MonsterHealthController = require(HpUtils:WaitForChild("MonsterHealthController"))

local ASSET_FOLDER = "NpcAssets"
local LION_NAME = "Lion"
local SOUND_NAME = "Skill1_Sound"
local SPAWN_NAME = "LionSpawn"
local CONTAINER_NAME = "PlayerProjectiles"

local SPEED = 600
local LIFE_TIME = 1.8
local HIT_RADIUS = 16
local UP_REACH = 40
local DOWN_REACH = 2000
local SPAWN_FORWARD = 5
local MAX_ALIVE = 3
local MIN_AXIS = 0.05

local LION_BONUS = 1.35
local BASE_ROOT_HEIGHT = 2
local SCALE_MIN = 0.35
local SCALE_MAX = 8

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
local Container = nil
local NpcFolder = nil
local Started = false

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
	if scale == 1 then
		return
	end

	if isModel then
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
	part.Anchored = true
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

local function GetScale(char: Model): number
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	local height = (root and root:IsA("BasePart")) and root.Size.Y or BASE_ROOT_HEIGHT
	if height <= 0 then
		height = BASE_ROOT_HEIGHT
	end

	return math.clamp((height / BASE_ROOT_HEIGHT) * LION_BONUS, SCALE_MIN, SCALE_MAX)
end

local function GetOrigin(char: Model): (Vector3?, CFrame?)
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil, nil
	end

	local spawn = char:FindFirstChild(SPAWN_NAME, true)
	if spawn and spawn:IsA("Attachment") then
		return spawn.WorldPosition, root.CFrame
	end

	return root.Position, root.CFrame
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

	local current = GetPivot(entry)
	local fromPos = current.Position
	local travel = entry.speed * dt
	local toPos = fromPos + (entry.direction * travel)

	SetPivot(entry, CFrame.new(toPos) * entry.rotation)

	local folder = GetNpcFolder()
	if not folder then
		return true
	end

	local dir = entry.flatDir
	local segLength = math.max(travel, 0.001)
	local yMin = math.min(fromPos.Y, toPos.Y) - DOWN_REACH
	local yMax = math.max(fromPos.Y, toPos.Y) + UP_REACH

	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then continue end
		if entry.hitList[model] then continue end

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
		DamageNpc(model, entry.damage, entry.userId)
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

function HerculesSkill.Fire(char: Model, plr: Player?, damage: number): boolean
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

	local template, isModel = GetTemplate()
	if not template then
		return false
	end

	local originPos, originCF = GetOrigin(char)
	if not originPos or not originCF then
		return false
	end

	local scale = GetScale(char)

	local aim = originPos + (originCF.LookVector * 100)
	local flat = Vector3.new(aim.X, originPos.Y, aim.Z)
	if (flat - originPos).Magnitude < 1 then
		flat = originPos + (originCF.LookVector * 100)
	end

	local rotation = CFrame.lookAt(originPos, flat)
	rotation = rotation - rotation.Position

	local direction = rotation.LookVector
	local flatDir = Vector3.new(direction.X, 0, direction.Z)
	if flatDir.Magnitude < 0.001 then
		flatDir = DEFAULT_FORWARD
	else
		flatDir = flatDir.Unit
	end

	local clone = template:Clone()

	ApplyScale(clone, isModel, scale)
	LockProjectile(clone)

	clone.Parent = GetContainer()

	local spawnCF = CFrame.new(originPos + (direction * SPAWN_FORWARD * scale)) * rotation

	if isModel then
		clone:PivotTo(spawnCF)
	else
		clone.CFrame = spawnCF
	end

	PlaySpawnSound(clone)

	table.insert(Projectiles, {
		instance = clone,
		isModel = isModel,
		char = char,
		userId = plr and plr.UserId or nil,
		direction = direction,
		flatDir = flatDir,
		rotation = rotation,
		speed = SPEED * scale,
		radius = HIT_RADIUS * scale,
		damage = damage,
		hitList = {},
		expire = os.clock() + LIFE_TIME,
	})

	AliveByChar[char] = alive + 1

	StartStep()
	return true
end

return HerculesSkill