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

local function BestCoinId(list, best, owned)
	if type(best) ~= "number" or best % 1 ~= 0 or best < 1 then
		best = 1
	end
	local data = list[best]
	if data and not IsSpecial(data) then
		return best
	end
	local fallback = 1
	if type(owned) == "table" then
		for _, entry in ipairs(owned) do
			if type(entry) == "number" then
				local entryData = list[entry]
				if entryData and not IsSpecial(entryData) and entry > fallback then
					fallback = entry
				end
			end
		end
	end
	return fallback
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

		eq.BestDna = BestCoinId(Bag, eq.BestDna, eq.OwnedDnas)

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