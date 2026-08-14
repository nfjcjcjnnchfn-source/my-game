local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

local Services = ServerScriptService:WaitForChild("Services")
local DataManager = require(Services:WaitForChild("DataManager"))

return function (plr : Player, ToolId : number)
	local PurchaseResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		local itm_next_vip = ToolId == 12
		local itm_before_vip = 10
		local vip_itm = 11
		if ToolId == vip_itm then
			if dt.Gamepasses["VIP"] then
				if not table.find(dt.Equipments.ItemsOwned, 11) then
					table.insert(dt.Equipments.ItemsOwned, 11)
				end
				if dt.Equipments.BestItem < 11 then
					dt.Equipments.BestItem = 11
				end
				PurchaseResult = true
				return
			else
				return
			end
		end
		local can_skip = (dt.Equipments.BestItem == itm_before_vip or dt.Equipments.BestItem == vip_itm) and itm_next_vip
		if dt.Equipments.BestItem + 1 < ToolId and not can_skip then
			return
		end
		local replacing = ToolId == 2 and dt.Equipments.BestItem == 1
		if table.find(dt.Equipments.ItemsOwned, ToolId) and not replacing then
			return
		end
		local ItmData = ClientDataStorageMdl.Income_Item[ToolId]
		if not ItmData then
			return
		end
		local ToolPrice = ItmData.Price
		if not ToolPrice then
			return
		end
		if dt.Stats.Coins < ToolPrice then
			return
		end
		dt.Stats.Coins -= ToolPrice
		if ToolId > dt.Equipments.BestItem then
			dt.Equipments.BestItem = ToolId
		end
		table.insert(dt.Equipments.ItemsOwned, ToolId)
		PurchaseResult = true		
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
		return
	end)
	return PurchaseResult
end