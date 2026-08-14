local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local ClientDataStorage =require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))

return function (plr : Player, ToolId : number)
	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		if ToolId == #ClientDataStorage.Bag_Item then
			if not dt.Gamepasses["InfiniteSize"] then
				return
			else
				dt.Equipments.CurrentDna = "Apophis"
				EquipResult = true
				MainRemote:FireClient(plr, "UpdateLocalData", dt)
				MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
				return
			end
		end
		if ToolId == 8 then
			if not dt.Gamepasses["VIP"] then
				return
			else
				if dt.Equipments.BestItem < 8 then
					dt.Equipments.BestItem = 8
				end
				dt.Equipments.CurrentDna = ToolId
				EquipResult = true
				MainRemote:FireClient(plr, "UpdateLocalData", dt)
				MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
				return
			end
		end
		if dt.Equipments.BestDna < ToolId then
			EquipResult = false
			return
		end
		if not table.find(dt.Equipments.OwnedDnas, ToolId) then
			EquipResult = false
			return
		end
		if dt.Equipments.CurrentDna == ToolId then
			EquipResult = true
			return
		end
		dt.Equipments.CurrentDna = ToolId
		EquipResult = true
		MainRemote:FireClient(plr, "UpdateLocalData", dt)
		MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
		return
	end)
	return EquipResult
end