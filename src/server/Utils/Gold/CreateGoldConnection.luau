local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")
local Events = ReplicatedStorage:WaitForChild("Events")
local F2PEvents = Events:WaitForChild("F2P")

local DataManager = require(Services:WaitForChild("DataManager"))

return function(plr: Player)
	local working = true
	local child_conn
	child_conn = Players.ChildRemoved:Connect(function(p)
		if p.Name == plr.Name then
			working = false
			child_conn:Disconnect()
			child_conn = nil
		end
	end)
	while working do
		task.wait(60)
		if plr and working then
			DataManager:UpdatePlayerData(plr, function(dt)
				if not dt.Stats["Gold"] then
					dt.Stats.Gold = 0
				end
				dt.Stats.Gold += 1
				F2PEvents:WaitForChild("Update"):FireClient(plr, dt.Stats.Gold)
			end)
		else
			working = false
			return
		end
	end
end