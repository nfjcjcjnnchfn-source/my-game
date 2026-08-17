local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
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

return function(plr: Player, ToolId: number)
	if type(ToolId) ~= "number" or ToolId % 1 ~= 0 or ToolId < 1 then
		return false
	end

	local Items = ClientDataStorage.Income_Item
	local data = Items[ToolId]
	if not data then
		return false
	end

	local purchased = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local eq = dt.Equipments
		if type(eq.ItemsOwned) ~= "table" then
			eq.ItemsOwned = { 1 }
		end
		if not table.find(eq.ItemsOwned, 1) then
			table.insert(eq.ItemsOwned, 1)
		end
		if type(eq.BestItem) ~= "number" or eq.BestItem < 1 then
			eq.BestItem = 1
		end

		if IsSpecial(data) then
			local key = PassKey(data)
			if not key or not dt.Gamepasses[key] then
				return
			end
			if not table.find(eq.ItemsOwned, ToolId) then
				table.insert(eq.ItemsOwned, ToolId)
			end
			purchased = true
			return
		end

		if table.find(eq.ItemsOwned, ToolId) then
			return
		end

		if CoinRank(Items, ToolId) > CoinRank(Items, eq.BestItem) + 1 then
			return
		end

		local price = data.Price
		if type(price) ~= "number" or dt.Stats.Coins < price then
			return
		end

		dt.Stats.Coins -= price
		table.insert(eq.ItemsOwned, ToolId)
		if ToolId > eq.BestItem then
			eq.BestItem = ToolId
		end
		purchased = true
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
	end)

	return purchased
end