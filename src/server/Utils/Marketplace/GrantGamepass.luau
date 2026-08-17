local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Events = ReplicatedStorage:WaitForChild("Events")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")
local MarketplaceEvents = Events:WaitForChild("Marketplace")

local GrantGamepass = {}

local function ensureOwned(list, value)
	if not table.find(list, value) then
		table.insert(list, value)
	end
end

local function passKeyOf(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

function GrantGamepass.Seed(dt, gamepassName)
	if type(gamepassName) ~= "string" then
		return false
	end
	if dt.Gamepasses[gamepassName] then
		return false
	end

	dt.Gamepasses[gamepassName] = true

	local equipments = dt.Equipments
	if type(equipments.ItemsOwned) ~= "table" then
		equipments.ItemsOwned = { 1 }
	end
	if type(equipments.OwnedDnas) ~= "table" then
		equipments.OwnedDnas = { 1 }
	end
	if type(equipments.BestItem) ~= "number" or equipments.BestItem < 1 then
		equipments.BestItem = 1
	end
	if type(equipments.BestDna) ~= "number" or equipments.BestDna < 1 then
		equipments.BestDna = 1
	end

	for index, itemData in ipairs(ClientDataStorage_Module.Income_Item) do
		if (itemData.VipItem or itemData.GamePassItem) and passKeyOf(itemData) == gamepassName then
			ensureOwned(equipments.ItemsOwned, index)
		end
	end

	for index, dnaData in ipairs(ClientDataStorage_Module.Bag_Item) do
		if (dnaData.VipItem or dnaData.GamePassItem) and passKeyOf(dnaData) == gamepassName then
			if dnaData.GamePassItem then
				ensureOwned(equipments.OwnedDnas, dnaData.Name)
			else
				ensureOwned(equipments.OwnedDnas, index)
			end
		end
	end

	return true
end

function GrantGamepass.Notify(player, dt, gamepassName)
	MainRemote:FireClient(player, "UpdateLocalData", dt)
	MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase", gamepassName)
end

return GrantGamepass