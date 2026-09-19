local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local button = script.Parent
local joinPoliceEvent = ReplicatedStorage:WaitForChild("JoinCitizenTeam")

button.MouseButton1Click:Connect(function()
    joinPoliceEvent:FireServer()
    task.wait(1)
    LocalPlayer:LoadCharacter()
end)

