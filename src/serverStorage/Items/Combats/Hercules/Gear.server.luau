local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Source = Assets:WaitForChild("Gear"):WaitForChild("HerculesGear")

local Utils = ServerScriptService:WaitForChild("Utils")
local NpcUtils = Utils:WaitForChild("Npc")
local HerculesSkill = require(NpcUtils:WaitForChild("HerculesSkill"))

local GEAR_NAME = "HerculesGear"
local COOLDOWN = 2
local DAMAGE = 500000000

local GEAR = {
	Handle = {
		Limbs = { "LeftHand", "Left Arm" },
		Pos = Vector3.new(0.094611, 0.282957, -2.278030),
		Rot = Vector3.new(-1.443607, 0.014205, -0.000198),
		Size = Vector3.new(0.206282, 4.744486, 0.412564),
		Mesh = Vector3.new(2.062822, 3.094232, 2.062822),
	},
	Shield = {
		Limbs = { "RightLowerArm", "Right Arm" },
		Pos = Vector3.new(0.107041, -0.502095, -0.138165),
		Rot = Vector3.new(-0.202924, -1.591757, -1.919388),
		Size = Vector3.new(3.385389, 3.982811, 0.398281),
		Mesh = Vector3.new(2.987108, 2.987108, 2.987108),
	},
}

local owner = nil
local current = nil
local lastFire = 0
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

	local old = char:FindFirstChild(GEAR_NAME)
	while old do
		old:Destroy()
		old = char:FindFirstChild(GEAR_NAME)
	end

	for _, item in char:GetDescendants() do
		if item:IsA("Weld") and (item.Name == "HandleWeld" or item.Name == "ShieldWeld") then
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

	local offset = CFrame.new(info.Pos * base)
		* CFrame.fromOrientation(info.Rot.X, info.Rot.Y, info.Rot.Z)

	part.Size = info.Size * base

	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	if mesh and info.Mesh.Magnitude > 0 then
		mesh.Scale = info.Mesh * base
	end

	local weld = limb:FindFirstChild(part.Name .. "Weld")
	if weld and weld:IsA("Weld") then
		weld.C0 = offset
		weld.C1 = CFrame.new()
	end

	part.CFrame = limb.CFrame * offset
end

local function attach(char)
	detach(char)

	local gear = Source:Clone()
	gear.Name = GEAR_NAME

	for name, info in GEAR do
		local part = gear:FindFirstChild(name)
		local limb = resolveLimb(char, info.Limbs)

		if part and limb then
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false

			local weld = Instance.new("Weld")
			weld.Name = name .. "Weld"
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
	current = char

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		bonds[#bonds + 1] = hum.Died:Connect(function()
			detach(char)
			current = nil
		end)
	end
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

Skill.OnServerEvent:Connect(function(plr)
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
	if (now - lastFire) < COOLDOWN then
		return
	end
	lastFire = now

	HerculesSkill.Fire(char, plr, DAMAGE)
end)