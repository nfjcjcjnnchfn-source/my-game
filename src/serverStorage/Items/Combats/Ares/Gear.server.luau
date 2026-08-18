local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")

local Assets = ReplicatedStorage:WaitForChild("Assets")

local Utils = ServerScriptService:WaitForChild("Utils")
local NpcUtils = Utils:WaitForChild("Npc")
local HerculesSkill = require(NpcUtils:WaitForChild("HerculesSkill"))

local GEAR_NAME = "AresGear"
local SOURCE_NAME = "AresGear"
local SKILL_PROFILE = "Ares"
local COOLDOWN = 2
local EQUIP_GUARD = 0.25

local SWORD_SCALE = 3.2
local SWORD_DROP = 0.95
local SWORD_FORWARD = 2.4
local SHIELD_SCALE = 1
local SHIELD_DROP = 0
local SHIELD_FORWARD = 0

local GEAR = {
	Handle = {
		Limbs = { "LeftHand", "Left Arm" },
		Pos = Vector3.new(0.094611, 0.282957, -2.278030),
		Rot = Vector3.new(-1.443607, 0.014205, -0.000198),
		Scale = SWORD_SCALE,
		Drop = SWORD_DROP,
		Forward = SWORD_FORWARD,
	},
	Shield = {
		Limbs = { "RightLowerArm", "Right Arm" },
		Pos = Vector3.new(0.107041, -0.502095, -0.138165),
		Rot = Vector3.new(-0.202924, -1.591757, -1.919388),
		Scale = SHIELD_SCALE,
		Drop = SHIELD_DROP,
		Forward = SHIELD_FORWARD,
	},
}

local WELD_PREFIX = "Ares"

local BASE = {}
local Source = nil
local SourceWatch = nil

local function readBase()
	table.clear(BASE)

	if not Source then
		return
	end

	for name in GEAR do
		local part = Source:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then
			continue
		end

		local mesh = part:FindFirstChildOfClass("SpecialMesh")

		BASE[name] = {
			Size = part.Size,
			Mesh = mesh and mesh.Scale or nil,
		}
	end
end

local function resolveSource()
	local folder = Assets:FindFirstChild("Gear")
	if not folder then
		Source = nil
		return nil
	end

	local model = folder:FindFirstChild(SOURCE_NAME)
	if model == Source then
		return Source
	end

	Source = model
	readBase()

	return Source
end

local function watchSource()
	if SourceWatch then
		return
	end

	local folder = Assets:FindFirstChild("Gear")
	if not folder then
		return
	end

	SourceWatch = folder.ChildAdded:Connect(function(child)
		if child.Name == SOURCE_NAME then
			resolveSource()
		end
	end)
end

resolveSource()
watchSource()

local owner = nil
local current = nil
local lastFire = 0
local equipTime = 0
local bonds = {}

local function clearBonds()
	for _, bond in bonds do
		bond:Disconnect()
	end
	table.clear(bonds)
end

local function detach(char)
	clearBonds()

	if not char then
		return
	end

	pcall(HerculesSkill.Clear, char, SKILL_PROFILE)

	local old = char:FindFirstChild(GEAR_NAME)
	while old do
		old:Destroy()
		old = char:FindFirstChild(GEAR_NAME)
	end

	for _, item in char:GetDescendants() do
		if item:IsA("Weld") and item.Name:sub(1, #WELD_PREFIX) == WELD_PREFIX then
			item:Destroy()
		end
	end
end

local function resolveLimb(char, names)
	for _, name in names do
		local limb = char:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			return limb
		end
	end
	return nil
end

local function fit(part, limb, info)
	if not part.Parent or not limb.Parent then
		return
	end

	local base = limb.Size.Y
	if base <= 0 then
		return
	end

	local scale = info.Scale or 1
	local drop = info.Drop or 0
	local forward = info.Forward or 0

	local pos = Vector3.new(info.Pos.X, info.Pos.Y - drop, info.Pos.Z - forward)

	local offset = CFrame.new(pos * base)
		* CFrame.fromOrientation(info.Rot.X, info.Rot.Y, info.Rot.Z)

	local source = BASE[part.Name]

	if source then
		part.Size = source.Size * base * scale

		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		if mesh and source.Mesh then
			mesh.Scale = source.Mesh * base * scale
		end
	end

	local weld = limb:FindFirstChild(WELD_PREFIX .. part.Name .. "Weld")
	if weld and weld:IsA("Weld") then
		weld.C0 = offset
		weld.C1 = CFrame.new()
	end

	part.CFrame = limb.CFrame * offset
end

local function prepare(char)
	if not char or not char.Parent then
		return
	end

	task.spawn(function()
		pcall(HerculesSkill.Prepare, char, true, SKILL_PROFILE)
	end)
end

local function bindScaleHooks(char)
	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		bonds[#bonds + 1] = root:GetPropertyChangedSignal("Size"):Connect(function()
			prepare(char)
		end)
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end

	local heightValue = hum:FindFirstChild("BodyHeightScale")
	if heightValue and heightValue:IsA("NumberValue") then
		bonds[#bonds + 1] = heightValue:GetPropertyChangedSignal("Value"):Connect(function()
			prepare(char)
		end)
	end

	bonds[#bonds + 1] = hum.Died:Connect(function()
		detach(char)
		current = nil
	end)
end

local function attach(char)
	detach(char)

	current = char

	local source = resolveSource()

	if not source then
		bindScaleHooks(char)
		prepare(char)
		return
	end

	local gear = source:Clone()
	gear.Name = GEAR_NAME

	for name, info in GEAR do
		local part = gear:FindFirstChild(name)
		local limb = resolveLimb(char, info.Limbs)

		if part and part:IsA("BasePart") and limb then
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false

			local weld = Instance.new("Weld")
			weld.Name = WELD_PREFIX .. name .. "Weld"
			weld.Part0 = limb
			weld.Part1 = part
			weld.Parent = limb

			fit(part, limb, info)

			bonds[#bonds + 1] = limb:GetPropertyChangedSignal("Size"):Connect(function()
				fit(part, limb, info)
			end)
		end
	end

	gear.Parent = char

	bindScaleHooks(char)
	prepare(char)
end

local function getDamage(plr: Player): number
	local value = tonumber(plr:GetAttribute("Damage"))
	if not value or value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	return value
end

Tool.Equipped:Connect(function()
	local char = Tool.Parent
	if not char or not char:IsA("Model") then
		return
	end

	local plr = Players:GetPlayerFromCharacter(char)
	if not plr then
		return
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end

	owner = plr
	equipTime = os.clock()
	lastFire = os.clock()
	attach(char)
end)

Tool.Unequipped:Connect(function()
	detach(current)
	current = nil
end)

Tool.AncestryChanged:Connect(function()
	if Tool:IsDescendantOf(game) then
		return
	end

	detach(current)
	current = nil
	owner = nil
end)

Skill.OnServerEvent:Connect(function(plr, aim)
	if plr ~= owner then
		return
	end

	local char = plr.Character
	if not char or char ~= Tool.Parent then
		return
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end

	local now = os.clock()
	if (now - equipTime) < EQUIP_GUARD then
		return
	end
	if (now - lastFire) < COOLDOWN then
		return
	end
	lastFire = now

	local direction = nil
	if typeof(aim) == "Vector3" then
		local flat = Vector3.new(aim.X, 0, aim.Z)
		if flat.Magnitude == flat.Magnitude and flat.Magnitude > 0.001 then
			direction = flat.Unit
		end
	end

	HerculesSkill.Fire(char, plr, getDamage(plr), direction, SKILL_PROFILE)
end)