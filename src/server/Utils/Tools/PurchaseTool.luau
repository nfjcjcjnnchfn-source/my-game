local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

local Services = ServerScriptService:WaitForChild("Services")
local DataManager = require(Services:WaitForChild("DataManager"))

local VIP_ITEM = 11
local AFTER_VIP_ITEM = 12
local BEFORE_VIP_ITEM = 10

return function(plr: Player, ToolId: number)
	if type(ToolId) ~= "number" or ToolId % 1 ~= 0 or ToolId < 1 then
		return false
	end

	local purchased = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local equipments = dt.Equipments
		local hasVip = dt.Gamepasses["VIP"] == true

		if ToolId == VIP_ITEM then
			if not hasVip then
				return
			end
			if not table.find(equipments.ItemsOwned, VIP_ITEM) then
				table.insert(equipments.ItemsOwned, VIP_ITEM)
			end
			if equipments.BestItem < VIP_ITEM then
				equipments.BestItem = VIP_ITEM
			end
			purchased = true
			return
		end

		local itmData = ClientDataStorage.Income_Item[ToolId]
		if not itmData then
			return
		end

		local canSkipToChair = (equipments.BestItem == BEFORE_VIP_ITEM or equipments.BestItem == VIP_ITEM)
			and ToolId == AFTER_VIP_ITEM
		local vipUnlocked = hasVip and ToolId <= AFTER_VIP_ITEM
		local withinFrontier = equipments.BestItem + 1 >= ToolId
		if not (withinFrontier or canSkipToChair or vipUnlocked) then
			return
		end

		local replacing = ToolId == 2 and equipments.BestItem == 1
		if table.find(equipments.ItemsOwned, ToolId) and not replacing then
			return
		end

		local price = itmData.Price
		if type(price) ~= "number" or dt.Stats.Coins < price then
			return
		end

		dt.Stats.Coins -= price
		if ToolId > equipments.BestItem then
			equipments.BestItem = ToolId
		end
		if not table.find(equipments.ItemsOwned, ToolId) then
			table.insert(equipments.ItemsOwned, ToolId)
		end
		purchased = true
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
	end)

	return purchased
end