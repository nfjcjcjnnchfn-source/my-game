local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ToggleRadioPlay = ReplicatedStorage:WaitForChild("ToggleRadioPlay")

local button = script.Parent

button.MouseButton1Click:Connect(function()
	ToggleRadioPlay:FireServer()
end)
