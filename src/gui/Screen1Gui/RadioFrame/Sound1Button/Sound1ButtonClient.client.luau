local ReplicatedStorage = game:GetService("ReplicatedStorage")
local button = script.Parent

button.MouseButton1Click:Connect(function()
    ReplicatedStorage:WaitForChild("ChangeRadioSound"):FireServer(106820662863421)
end)

