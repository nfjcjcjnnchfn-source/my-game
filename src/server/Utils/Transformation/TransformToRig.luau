local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Events")
local TransformFolder = Remotes:WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

return function(Plr: Player, Char: Model)
	if Plr:GetAttribute("Transforming") then
		return false
	end

	if not Char or not Char:IsA("Model") then
		warn("[TransformToRig] Invalid saved character for " .. Plr.Name)
		return false
	end

	local PlrChar = Plr.Character
	if not PlrChar then return false end

	local PlrHum = PlrChar:FindFirstChildOfClass("Humanoid")
	if not PlrHum or PlrHum.Health <= 0 then return false end

	local OldRootPart = PlrChar:FindFirstChild("HumanoidRootPart")
	if not OldRootPart then return false end

	Plr:SetAttribute("Transforming", true)

	local EquippedTool = PlrChar:FindFirstChildOfClass("Tool")
	local EquippedToolName = EquippedTool and EquippedTool.Name or nil
	if EquippedTool then
		PlrHum:UnequipTools()
	end

	local NewChar = Char:Clone()
	NewChar.Name = Plr.Name
	NewChar:SetAttribute("Transformation", false)

	local NewRootPart = NewChar:FindFirstChild("HumanoidRootPart")
	if not NewRootPart then
		NewChar:Destroy()
		Plr:SetAttribute("Transforming", nil)
		warn("[TransformToRig] Saved character has no HumanoidRootPart for " .. Plr.Name)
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
	OldChar:Destroy()

	Event:FireClient(Plr, 1)

	if EquippedToolName then
		task.delay(0.3, function()
			if not Plr.Parent then return end
			local backpack = Plr:FindFirstChildOfClass("Backpack")
			if not backpack then return end
			local tool = backpack:FindFirstChild(EquippedToolName)
			local hum = Plr.Character and Plr.Character:FindFirstChildOfClass("Humanoid")
			if tool and hum then
				hum:EquipTool(tool)
			end
		end)
	end

	task.delay(0.5, function()
		Plr:SetAttribute("Transforming", nil)
	end)

	return true
end