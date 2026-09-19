local ReplicatedStorage = game:GetService("ReplicatedStorage")
local button = script.Parent

button.MouseButton1Click:Connect(function()
	ReplicatedStorage:WaitForChild("ChangeRadioSound"):FireServer(101173426727971)
end)

