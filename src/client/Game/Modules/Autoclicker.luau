local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Autoclicker = {};
Autoclicker.Connections = {};
Autoclicker.LastActivationTime = 0;

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local LocalPlayer = Players.LocalPlayer

local LocalData = require(Client:WaitForChild("LocalData"))

if not LocalData.IsLoaded then
	repeat task.wait(.1) until LocalData.IsLoaded
end

function Autoclicker:Init()
	local run_service_conn
	run_service_conn = RunService.Heartbeat:Connect(function()
		if LocalData.Data.AutoclickerEnabled then
			if not LocalData.Data.Equipments or not LocalPlayer.Character then
				return
			end
			local CurrentTool = LocalData.Data.Equipments.CurrentItem
			local CurrentItem = LocalPlayer.Character:FindFirstChildOfClass("Tool")
			if not CurrentItem or CurrentItem.Name == "Fists" or CurrentItem.Name == "Stomp" then
				return
			end

			local currentTime = tick()
			if currentTime - Autoclicker.LastActivationTime >= 0.1 then
				CurrentItem:Activate()
				Autoclicker.LastActivationTime = currentTime
			end
		end
	end)
end

function Autoclicker:Stop()
	for _, connection in Autoclicker.Connections do
		connection:Disconnect()
		connection = nil
	end
end

return Autoclicker;