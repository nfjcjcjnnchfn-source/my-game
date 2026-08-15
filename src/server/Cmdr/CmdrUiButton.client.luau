local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"))

local ADMINS = {
	[3895570696] = true,
	[9309614098] = true,
	[10415314234] = true,
}

if not ADMINS[player.UserId] then
	return
end

local gui = Instance.new("ScreenGui")
gui.Name = "CmdrTopButtonGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local insetTop = GuiService:GetGuiInset().Y

local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(36, 36)
button.Position = UDim2.fromOffset(72, insetTop + 6)
button.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
button.BorderSizePixel = 0
button.Text = "CMD"
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextScaled = true
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(80, 80, 80)
stroke.Thickness = 1.2
stroke.Parent = button

button.MouseButton1Click:Connect(function()
	Cmdr:Toggle()
end)
