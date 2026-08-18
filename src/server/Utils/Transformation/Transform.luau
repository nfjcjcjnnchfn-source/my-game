local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Remotes = ReplicatedStorage:WaitForChild("Events")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local TransformFolder = Remotes:WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

local TransformList = require(Public:WaitForChild("Transformations"))
local Transformations = ServerStorage:WaitForChild("Transformations")

local function StashTools(plr: Player, char: Model): string?
	local backpack = plr:FindFirstChildOfClass("Backpack")
	local equippedName = nil

	for _, item in char:GetChildren() do
		if item:IsA("Tool") then
			if not equippedName then
				equippedName = item.Name
			end
			if backpack then
				item.Parent = backpack
			end
		end
	end

	return equippedName
end

return function(Plr: Player, TransformId: string)
	if Plr:GetAttribute("Transforming") then
		return false
	end

	local TransformData = TransformList[TransformId]
	local TransformModel = Transformations:FindFirstChild(TransformId)
	if not TransformData or not TransformModel then
		return false
	end

	local PlrChar = Plr.Character
	if not PlrChar then return false end

	local PlrHum = PlrChar:FindFirstChildOfClass("Humanoid")
	if not PlrHum or PlrHum.Health <= 0 then return false end

	local OldRootPart = PlrChar:FindFirstChild("HumanoidRootPart")
	if not OldRootPart then return false end

	Plr:SetAttribute("Transforming", true)

	Event:FireClient(Plr, 0)

	local EquippedToolName = StashTools(Plr, PlrChar)

	local NewChar = TransformModel:Clone()
	NewChar.Name = Plr.Name
	NewChar:SetAttribute("Transformation", true)

	local NewRootPart = NewChar:FindFirstChild("HumanoidRootPart")
	if not NewRootPart then
		NewChar:Destroy()
		Plr:SetAttribute("Transforming", nil)
		return false
	end

	local OldHum = NewChar:FindFirstChildOfClass("Humanoid")
	if OldHum then
		OldHum:Destroy()
	end

	local NewHumanoid = PlrHum:Clone()
	NewHumanoid.Parent = NewChar

	NewChar.PrimaryPart = NewRootPart
	NewRootPart.CFrame = OldRootPart.CFrame

	for _, part in ipairs(NewChar:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			if not part:FindFirstAncestorWhichIsA("Accessory") then
				part.CanCollide = true
			end
		end
	end

	NewHumanoid.AutoRotate = true
	NewHumanoid.PlatformStand = false

	local PlrAnim = PlrChar:FindFirstChild("Animate")
	if PlrAnim then
		local NewAnim = PlrAnim:Clone()
		NewAnim.Parent = NewChar
	end

	NewChar.Parent = workspace

	local OldChar = PlrChar
	Plr.Character = NewChar

	task.defer(function()
		if OldChar and OldChar.Parent then
			StashTools(Plr, OldChar)
			OldChar:Destroy()
		end
	end)

	Event:FireClient(Plr, 1)

	if EquippedToolName then
		task.delay(0.3, function()
			if not Plr.Parent then return end
			local backpack = Plr:FindFirstChildOfClass("Backpack")
			if not backpack then return end
			local tool = backpack:FindFirstChild(EquippedToolName)
			local hum = Plr.Character and Plr.Character:FindFirstChildOfClass("Humanoid")
			if tool and hum and hum.Health > 0 then
				hum:EquipTool(tool)
			end
		end)
	end

	task.delay(0.5, function()
		Plr:SetAttribute("Transforming", nil)
	end)

	return true
end