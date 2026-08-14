local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Services = ServerScriptService:WaitForChild("Services")
local DataFolder = ServerScriptService:WaitForChild("Data")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local DataManager = require(Services:WaitForChild("DataManager"))
local Codes = require(DataFolder:WaitForChild("Codes"))
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function (plr: Player, Code: string)
	local CodeData = Codes[Code]
	if not CodeData then
		return false
	end
	local Result = {nil,false}
	DataManager:UpdatePlayerData(plr, function(dt)
		if not dt.UsedCodes[Code] then
			if CodeData.Reward == "Gold" then
				dt.Stats.Gold += (CodeData.Count or 0)
			elseif CodeData.Reward == "CoinPack" then
				for Id, CoinPackData in ClientDataStorage_Module.DevProductId do
					if tonumber(tostring(Id):sub(#Id, #Id)) == CodeData.Count then
						local coin_pack = tonumber(Id:sub(#Id, #Id))
						if coin_pack then
							local time_mult = ClientDataStorage_Module.TimeMultiplier[coin_pack]
							if time_mult then
								time_mult *= 6
								local CurrentPlrStage = dt.Equipments.CurrentStage
								local CurrentItem = dt.Equipments.CurrentItem
								local ItemData = ClientDataStorage_Module.Income_Item[CurrentItem]
								local StageData = ClientDataStorage_Module.Stage_Item[CurrentPlrStage+1]
								local RebornData = ClientDataStorage_Module.Reborns[dt.Stats.Reborns]
								if ItemData and StageData and RebornData then
									time_mult *= ItemData.MuscleGain
									time_mult *= StageData.Multiplier
									time_mult *= RebornData.CoinBoost
									if dt.Gamepasses["DoubleCoin"] then
										time_mult *= 2
									end
									dt.Stats.Coins += time_mult
									MainRemote:FireClient(plr, "UpdateLocalData", dt)
									MainRemote:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
								end
							end
						end
					end
				end
			elseif CodeData.Reward == "RandomGamepass" then
				
			end
			dt.UsedCodes[Code] = true
			Result = {"Success! " .. CodeData.SuccessText, true}
			return
		else
			Result = {"You have already used this code!", false}
			return
		end
	end)
	return Result
end