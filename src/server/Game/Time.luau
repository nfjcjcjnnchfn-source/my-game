local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")

local DataManager = require(Services:WaitForChild("DataManager"))

local Time = {};

function Time:Init()
	task.spawn(function()
		while task.wait(5) do
			for _, player in game:GetService("Players"):GetPlayers() do
				if not player or not player:IsDescendantOf(Players) or not DataManager:GetPlayerData(player) then
					continue
				end
				DataManager:UpdatePlayerData(player, function(dt)
					dt.Stats.TimePlayed += 5
				end)
			end
		end
	end)
end

return Time;