local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local StartMoreBooster = {};
local Cache = {};

local Events = ReplicatedStorage:WaitForChild("Events")
local Services = ServerScriptService:WaitForChild("Services")
local DataManager = require(Services:WaitForChild("DataManager"))

local PostEvent = Events:WaitForChild("Boosts"):WaitForChild("Post")

function StartMoreBooster:Init()
	Players.PlayerAdded:Connect(function(plr: Player)
		task.wait(5)
		local data = DataManager:GetPlayerData(plr)
		if not data then
			task.wait(10)
		end
		DataManager:UpdatePlayerData(plr, function(dt)
			if dt then
				for _, data in dt.Boosts do
					if data.BoostType == "MoreLift" then
						data.Boost = 1
						Cache[plr.UserId] = 1
					end
				end
				while plr:IsDescendantOf(Players) do
					task.wait(60)
					for _, data in dt.Boosts do
						if data.BoostType == "MoreLift" and Cache[plr.UserId] < 100 then
							if data.Boost < 100 then
								data.Boost = data.Boost + 1
								Cache[plr.UserId] += 1
								PostEvent:FireClient(plr, data)
							end
						end
					end
				end
				Cache[plr.UserId] = nil
			end
		end)
	end)
end

return StartMoreBooster;