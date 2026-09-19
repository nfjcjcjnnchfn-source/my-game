local ReplicatedStorage = game:GetService("ReplicatedStorage")
local button = script.Parent

button.MouseButton1Click:Connect(function()
	ReplicatedStorage:WaitForChild("ChangeRadioSound"):FireServer(128384309226109)
end)

