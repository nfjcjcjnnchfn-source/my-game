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

function GrantGamepass.Seed(dt, gamepassName)
	if dt.Gamepasses[gamepassName] then
		return false
	end

	dt.Gamepasses[gamepassName] = true

	local equipments = dt.Equipments
	equipments.ItemsOwned = equipments.ItemsOwned or { 1 }
	equipments.OwnedDnas = equipments.OwnedDnas or { 1 }

	local isVip = gamepassName == "VIP"

	for index, itemData in ipairs(ClientDataStorage_Module.Income_Item) do
		if isVip and itemData.VipItem then
			ensureOwned(equipments.ItemsOwned, index)
		end
	end

	for index, dnaData in ipairs(ClientDataStorage_Module.Bag_Item) do
		if isVip and dnaData.VipItem then
			ensureOwned(equipments.OwnedDnas, index)
		elseif dnaData.GamePassItem and dnaData.GamePassKey == gamepassName then
			ensureOwned(equipments.OwnedDnas, dnaData.Name)
		end
	end

	return true
end

function GrantGamepass.Notify(player, dt, gamepassName)
	MainRemote:FireClient(player, "UpdateLocalData", dt)
	MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase", gamepassName)
end

return GrantGamepass