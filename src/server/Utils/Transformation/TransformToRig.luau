local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Events")
local TransformFolder = Remotes:WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

return function(Plr: Player, Char: string)
	local PlrChar = Plr.Character
	if not PlrChar then return end
	local PlrHum = PlrChar:FindFirstChildOfClass("Humanoid")
	if not PlrHum or PlrHum.Health <= 0 then return end
	local EquippedTool = PlrChar:FindFirstChildOfClass("Tool")

	local OldRootPart = PlrChar:FindFirstChild("HumanoidRootPart")
	if not OldRootPart then return end

	local NewChar = Char:Clone()
	NewChar.Parent = workspace
	NewChar.Name = Plr.Name
	NewChar:SetAttribute("Transformation", false)

	local NewHum = NewChar:FindFirstChildOfClass("Humanoid")
	if NewHum then
		NewHum:Destroy()
	end

	local NewHumanoid = PlrHum:Clone()
	NewHumanoid.Parent = NewChar

	local NewRootPart = NewChar:FindFirstChild("HumanoidRootPart")

	local OldCFrame = OldRootPart.CFrame
	NewRootPart.CFrame = OldCFrame

	for _, part in ipairs(NewChar:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.CanCollide = true
		end
	end

	NewHumanoid.AutoRotate = true
	NewHumanoid.PlatformStand = false

	local PlrAnim = PlrChar:FindFirstChild("Animate")
	if PlrAnim then
		local NewAnim = PlrAnim:Clone()
		NewAnim.Parent = NewChar
	end

	local OldChar = PlrChar
	Plr.Character = NewChar

	OldChar:Destroy()
	Event:FireClient(Plr, 1)
	
	if EquippedTool then
		task.delay(.3, function ()
			local tool = Plr.Backpack:FindFirstChild(EquippedTool.Name)
			tool.Parent = Plr.Character
		end)
	end
	
	return true
end