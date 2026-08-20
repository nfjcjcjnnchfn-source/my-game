local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Events = ReplicatedStorage:FindFirstChild("Events")
Players.PlayerAdded:Connect(function(Player)
	for i, v in pairs(Events:GetChildren()) do
		local clone = v:Clone()
		clone.Parent = Player
	end
end)
-- Made by N0opimduMb3 lololololololol