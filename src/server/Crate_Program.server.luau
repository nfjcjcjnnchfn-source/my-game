local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Network = ReplicatedStorage:WaitForChild("Network")
local AssignEntity = Network:WaitForChild("AssignEntity")

local CrateSystem = workspace:WaitForChild("CrateSystem")

-- Connect all crates with a ClickDetector
for _, crate in ipairs(CrateSystem:GetChildren()) do
	if crate:IsA("Model") or crate:IsA("Part") then
		local detector = crate:FindFirstChild("Crate_Detector")
		if detector and detector:IsA("ClickDetector") then
			detector.MouseClick:Connect(function(player)
				AssignEntity:FireClient(player, "Open")
			end)
		end
	end
end

AssignEntity.OnServerEvent:Connect(function(player, action)
	if action == "Close" then
		AssignEntity:FireClient(player, "Close")
	end
end)
