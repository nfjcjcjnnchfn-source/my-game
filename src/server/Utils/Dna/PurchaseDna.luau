local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

local Services = ServerScriptService:WaitForChild("Services")
local DataManager = require(Services:WaitForChild("DataManager"))

return function (plr : Player, DnaId : number)
	local PurchaseResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		local Bag = ClientDataStorageMdl.Bag_Item
		local data = Bag[DnaId]
		if not data then return end
		local eq = dt.Equipments
		if type(eq.OwnedDnas) ~= "table" then eq.OwnedDnas = {1} end

		if data.VipItem then
			if not dt.Gamepasses["VIP"] then return end
			if not table.find(eq.OwnedDnas, DnaId) then table.insert(eq.OwnedDnas, DnaId) end
			PurchaseResult = true
			return
		end
		if data.GamePassItem then
			local key = data.GamePassKey
			if not (key and dt.Gamepasses[key]) then return end
			local store_id = DnaId == #Bag and "Apophis" or DnaId
			if not table.find(eq.OwnedDnas, store_id) then table.insert(eq.OwnedDnas, store_id) end
			PurchaseResult = true
			return
		end

		local function IsSpecial(id)
			local d = Bag[id]
			return d ~= nil and (d.VipItem == true or d.GamePassItem == true)
		end
		local function PrevCoinId(id)
			for i = id - 1, 1, -1 do
				if Bag[i] and not IsSpecial(i) then return i end
			end
			return 0
		end
		local function HighestCoinOwned()
			local best = 0
			for _, owned in eq.OwnedDnas do
				if type(owned) == "number" and Bag[owned] and not IsSpecial(owned) and owned > best then
					best = owned
				end
			end
			return best
		end

		if table.find(eq.OwnedDnas, DnaId) then return end
		if HighestCoinOwned() ~= PrevCoinId(DnaId) then return end

		local price = data.Price
		if type(price) ~= "number" then return end
		if dt.Stats.Coins < price then return end

		dt.Stats.Coins -= price
		table.insert(eq.OwnedDnas, DnaId)
		eq.BestDna = HighestCoinOwned()
		PurchaseResult = true
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
	end)
	return PurchaseResult
end