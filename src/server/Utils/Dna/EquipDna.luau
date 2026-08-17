local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function PassKey(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

local function OwnKey(data, id)
	if data.GamePassItem then
		return data.Name
	end
	return id
end

return function(plr: Player, DnaId: number)
	if type(DnaId) ~= "number" or DnaId % 1 ~= 0 or DnaId < 1 then
		return false
	end

	local Bag = ClientDataStorage.Bag_Item
	local data = Bag[DnaId]
	if not data then
		return false
	end

	local equipped = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local eq = dt.Equipments
		if type(eq.OwnedDnas) ~= "table" then
			eq.OwnedDnas = { 1 }
		end
		if not table.find(eq.OwnedDnas, 1) then
			table.insert(eq.OwnedDnas, 1)
		end
		if type(eq.BestDna) ~= "number" or eq.BestDna < 1 then
			eq.BestDna = 1
		end

		local ownKey = OwnKey(data, DnaId)

		if IsSpecial(data) then
			local key = PassKey(data)
			if not key or not dt.Gamepasses[key] then
				return
			end
			if not table.find(eq.OwnedDnas, ownKey) then
				table.insert(eq.OwnedDnas, ownKey)
			end
		elseif not table.find(eq.OwnedDnas, ownKey) then
			return
		end

		eq.CurrentDna = ownKey
		equipped = true
		MainRemote:FireClient(plr, "UpdateLocalData", dt)
		MainRemote:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
	end)

	return equipped
end