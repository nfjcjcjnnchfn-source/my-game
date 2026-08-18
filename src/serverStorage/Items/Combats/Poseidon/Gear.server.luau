local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")
local Handle = Tool:WaitForChild("Handle")

local HerculesSkill = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("Npc"):WaitForChild("HerculesSkill"))

local PROFILE = "Poseidon"
local COOLDOWN = 2
local EQUIP_GUARD = 0.2
local CHECK_INTERVAL = 2

local GRIP_POS = Vector3.new(0, 0, 0.06)
local GRIP_ROT = Vector3.new(-89, -180, 0)

local HANDLE_SCALE = 1
local SCALE_MIN = 0.05
local SCALE_MAX = 800

local baseHandleSize = Handle.Size
local baseMesh = Handle:FindFirstChildWhichIsA("SpecialMesh")
local baseMeshScale = baseMesh and baseMesh.Scale or nil

local baseAttachments = {}
for _, item in ipairs(Handle:GetChildren()) do
	if item:IsA("Attachment") then
		baseAttachments[item] = item.Position
	end
end

local function getScale(char)
	local factor = nil

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		local heightScale = hum:FindFirstChild("BodyHeightScale")
		if heightScale and heightScale:IsA("NumberValue") and heightScale.Value > 0 then
			factor = heightScale.Value
		end
	end

	if not factor then
		local limb = char:FindFirstChild("Right Arm")
			or char:FindFirstChild("RightUpperArm")
			or char:FindFirstChild("RightHand")
		if limb and limb:IsA("BasePart") and limb.Size.Y > 0 then
			factor = limb.Size.Y / 2
		end
	end

	if not factor or factor ~= factor or factor <= 0 or factor == math.huge then
		factor = 1
	end

	return math.clamp(factor * HANDLE_SCALE, SCALE_MIN, SCALE_MAX)
end

local function makeGrip(scale)
	local rot = CFrame.fromOrientation(math.rad(GRIP_ROT.X), math.rad(GRIP_ROT.Y), math.rad(GRIP_ROT.Z))
	return CFrame.new(GRIP_POS * scale) * rot
end

local currentScale = 0

local function fit(char)
	local scale = getScale(char)
	if math.abs(scale - currentScale) < 0.0001 then
		return
	end
	currentScale = scale

	Handle.Size = Vector3.new(
		math.max(baseHandleSize.X * scale, 0.05),
		math.max(baseHandleSize.Y * scale, 0.05),
		math.max(baseHandleSize.Z * scale, 0.05)
	)

	if baseMesh and baseMeshScale then
		baseMesh.Scale = baseMeshScale * scale
	end

	for attachment, basePos in pairs(baseAttachments) do
		if attachment.Parent == Handle then
			attachment.Position = basePos * scale
		end
	end

	Tool.Grip = makeGrip(scale)
end

local function lockHandle()
	Handle.Massless = true
	Handle.CanCollide = false
	Handle.CanQuery = false
	Handle.CanTouch = false
	Handle.CastShadow = false
end

local bonds = {}

local function clearBonds()
	for _, connection in ipairs(bonds) do
		if connection.Connected then
			connection:Disconnect()
		end
	end
	bonds = {}
end

local function isEquipped()
	local char = Tool.Parent
	if not char or not char:IsA("Model") then
		return nil
	end

	local plr = Players:GetPlayerFromCharacter(char)
	if not plr or plr.Character ~= char then
		return nil
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end

	return char
end

local function bindChar(char)
	clearBonds()
	lockHandle()
	currentScale = 0
	fit(char)

	local hum = char:FindFirstChildOfClass("Humanoid")

	if hum then
		local heightScale = hum:FindFirstChild("BodyHeightScale")
		if heightScale and heightScale:IsA("NumberValue") then
			table.insert(bonds, heightScale.Changed:Connect(function()
				fit(char)
			end))
		end

		local limb = char:FindFirstChild("Right Arm")
			or char:FindFirstChild("RightUpperArm")
			or char:FindFirstChild("RightHand")
		if limb and limb:IsA("BasePart") then
			table.insert(bonds, limb:GetPropertyChangedSignal("Size"):Connect(function()
				fit(char)
			end))
		end

		table.insert(bonds, hum.Died:Connect(function()
			clearBonds()
		end))
	end

	task.spawn(function()
		pcall(HerculesSkill.Prepare, char, true, PROFILE)
	end)
end

local equipTime = 0
local lastFire = 0
local currentChar = nil

Tool.Equipped:Connect(function()
	local char = isEquipped()
	if not char then
		return
	end

	currentChar = char
	equipTime = os.clock()
	bindChar(char)
end)

Tool.Unequipped:Connect(function()
	currentChar = nil
	clearBonds()
end)

Tool.AncestryChanged:Connect(function()
	if not Tool:IsDescendantOf(game) then
		currentChar = nil
		clearBonds()
	end
end)

Skill.OnServerEvent:Connect(function(plr, aim)
	local char = isEquipped()
	if not char or Players:GetPlayerFromCharacter(char) ~= plr then
		return
	end

	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local now = os.clock()

	if currentChar ~= char then
		currentChar = char
		equipTime = now
		bindChar(char)
	end

	if now - equipTime < EQUIP_GUARD then
		return
	end
	if now - lastFire < COOLDOWN then
		return
	end
	lastFire = now

	local direction
	if typeof(aim) == "Vector3" then
		local flat = Vector3.new(aim.X, 0, aim.Z)
		if flat.Magnitude == flat.Magnitude and flat.Magnitude > 0.05 and flat.Magnitude < math.huge then
			direction = flat.Unit
		end
	end

	if not direction then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		direction = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
	end

	local damage = plr:GetAttribute("Damage")
	if typeof(damage) ~= "number" or damage ~= damage or damage == math.huge or damage <= 0 then
		damage = 1
	end

	pcall(HerculesSkill.Fire, char, plr, damage, direction, PROFILE)
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - equipTime < CHECK_INTERVAL then
		return
	end

	local char = isEquipped()
	if char and char == currentChar then
		fit(char)
		task.spawn(function()
			pcall(HerculesSkill.Prepare, char, true, PROFILE)
		end)
	end
end)