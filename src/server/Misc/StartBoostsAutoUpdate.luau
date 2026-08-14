local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local DataFolder = ServerScriptService:WaitForChild("Data")
local Services = ServerScriptService:WaitForChild("Services")

local PlrsBoosts = require(DataFolder:WaitForChild("PlrsBoosts"))
local DataManager = require(Services:WaitForChild("DataManager"))

local loaded = false;

return function ()
	if loaded then
		return
	end
	loaded = true;
	
	while task.wait(1) do
		local boosts = PlrsBoosts
		for plr, plrBoosts in boosts do
			if #plrBoosts > 0 then
				for Id, BoostData in plrBoosts do
					if BoostData <= 0 then
						plrBoosts[Id] = nil
						DataManager:UpdatePlayerData(plr, function (dt)
							for id, boost in dt.Boosts do
								if boost.BoostType == Id then
									table.remove(dt.Boosts, id)
									break
								end
							end
						end)
					else
						BoostData -= 1
						plrBoosts[Id] = BoostData
						PlrsBoosts[plr] = plrBoosts
						DataManager:UpdatePlayerData(plr, function (dt)
							for id, boost in dt.Boosts do
								if boost.BoostType == Id then
									boost.Time = BoostData
									break
								end
							end
						end)
					end
				end
			end
		end
	end
end