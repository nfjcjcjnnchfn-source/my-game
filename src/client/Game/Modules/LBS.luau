local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lbs = {};
lbs.connection = {};

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Events = ReplicatedStorage:WaitForChild("Events")
local LeadEvent = Events:WaitForChild("Leaderboards")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local LocalData = require(Client:WaitForChild("LocalData"))

function lbs:Init()
	local conn
	conn = LeadEvent:WaitForChild("Update").OnClientEvent:Connect(function(rank, Leaderboard: Model, val)
		local client_f = Leaderboard:FindFirstChild("Leaderboard"):FindFirstChild("SurfaceGui"):FindFirstChild("ClientF")
		if rank then
			client_f.PName.Text = game.Players.LocalPlayer.Name
			client_f.PNo.Text = rank
			client_f.PValue.Text = val
		else
			client_f.PName.Text = ""
			client_f.PNo.Text = ""
			client_f.PValue.Text = ""
		end
	end)
	
end

function lbs:Stop()
	for _, conn in lbs.connection do
		conn:Disconnect()
	end
	lbs.connection = {}
end

return lbs;