local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

local Services = ServerScriptService:WaitForChild("Services")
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

local function CoinRank(list, id)
	local rank = 0
	for index, data in ipairs(list) do
		if index > id then
			break
		end
		if not IsSpecial(data) then
			rank += 1
		end
	end
	return rank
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

	local Bag = ClientDataStorageMdl.Bag_Item
	local data = Bag[DnaId]
	if not data then
		return false
	end

	local purchased = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local eq = dt.Equipments
		if type(eq.OwnedDnas) ~= "table" then
			eq.OwnedDnas = { 1 }
		end
		if not table.find(eq.OwnedDnas, 1) then
			table.insert(eq.OwnedDnas, 1)
		end

		eq.BestDna = BestCoinId(Bag, eq.BestDna, eq.OwnedDnas)

		if IsSpecial(data) then
			local key = PassKey(data)
			if not key or not dt.Gamepasses[key] then
				return
			end
			local ownKey = OwnKey(data, DnaId)
			if not table.find(eq.OwnedDnas, ownKey) then
				table.insert(eq.OwnedDnas, ownKey)
			end
			purchased = true
			return
		end

		if table.find(eq.OwnedDnas, DnaId) then
			return
		end

		if CoinRank(Bag, DnaId) > CoinRank(Bag, eq.BestDna) + 1 then
			return
		end

		local price = data.Price
		if type(price) ~= "number" or dt.Stats.Coins < price then
			return
		end

		dt.Stats.Coins -= price
		table.insert(eq.OwnedDnas, DnaId)
		if DnaId > eq.BestDna then
			eq.BestDna = DnaId
		end
		purchased = true
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
	end)

	return purchased
end