-- LocalScript (StarterPlayer > StarterPlayerScripts)

local player = game.Players.LocalPlayer
local mouse = player:GetMouse()

local gui = player.PlayerGui:WaitForChild("PickupGui")
local frame = gui:WaitForChild("NameFrame")
local label = frame:WaitForChild("NameLabel")

local remote = game.ReplicatedStorage:WaitForChild("PickupTool")

local currentTool = nil
local maxDistance = 15

local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local function GetHoveredTool()
	local target = mouse.Target
	if not target then return nil end

	local tool = target:FindFirstAncestorOfClass("Tool")
	if not tool then return nil end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return nil end

	local handle = tool:FindFirstChild("Handle")
	if not handle then return nil end

	local dist = (char.HumanoidRootPart.Position - handle.Position).Magnitude

	if dist <= maxDistance then
		return tool
	end

	return nil
end

RunService.RenderStepped:Connect(function()
	local tool = GetHoveredTool()

	if tool then
		currentTool = tool

		frame.Visible = true
		frame.Position = UDim2.new(0, mouse.X + 15, 0, mouse.Y - 10)
		label.Text = tool.Name
	else
		currentTool = nil
		frame.Visible = false
	end
end)

UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if currentTool then
			remote:FireServer(currentTool)
		end
	end
end)