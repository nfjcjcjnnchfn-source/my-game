local ReplicatedStorage = game:GetService("ReplicatedStorage")
local button = script.Parent

button.MouseButton1Click:Connect(function()
	ReplicatedStorage:WaitForChild("ChangeRadioSound"):FireServer(131858374150713)
end)

