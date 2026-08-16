local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))

return function (plr : Player, ToolId : number)
	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		local Bag = ClientDataStorage.Bag_Item
		local data = Bag[ToolId]
		if not data then return end
		local eq = dt.Equipments
		if type(eq.OwnedDnas) ~= "table" then eq.OwnedDnas = {1} end

		if data.GamePassItem then
			local key = data.GamePassKey
			if not (key and dt.Gamepasses[key]) then return end
			local store_id = ToolId == #Bag and "Apophis" or ToolId
			if not table.find(eq.OwnedDnas, store_id) then table.insert(eq.OwnedDnas, store_id) end
			eq.CurrentDna = store_id
			EquipResult = true
			MainRemote:FireClient(plr, "UpdateLocalData", dt)
			MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
			return
		end
		if data.VipItem then
			if not dt.Gamepasses["VIP"] then return end
			if not table.find(eq.OwnedDnas, ToolId) then table.insert(eq.OwnedDnas, ToolId) end
			eq.CurrentDna = ToolId
			EquipResult = true
			MainRemote:FireClient(plr, "UpdateLocalData", dt)
			MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
			return
		end

		if not table.find(eq.OwnedDnas, ToolId) then return end
		eq.CurrentDna = ToolId
		EquipResult = true
		MainRemote:FireClient(plr, "UpdateLocalData", dt)
		MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
	end)
	return EquipResult
end