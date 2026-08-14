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
		local itm_next_vip = DnaId == 9
		local itm_before_vip = 7
		local vip_itm = 8
		if DnaId == vip_itm then
			if dt.Gamepasses["VIP"] then
				if not table.find(dt.Equipments.ItemsOwned, vip_itm) then
					table.insert(dt.Equipments.ItemsOwned, DnaId)
				end
				if dt.Equipments.BestItem < 8 then
					dt.Equipments.BestItem = 8
				end
				PurchaseResult = true
				return
			else
				return
			end
		end
		local can_skip = (dt.Equipments.BestDna == itm_before_vip or dt.Gamepasses["VIP"]) and itm_next_vip
		if dt.Equipments.BestDna + 1 < DnaId and not can_skip and not (dt.Gamepasses["VIP"] and DnaId <= itm_next_vip) then
			return
		end
		if table.find(dt.Equipments.OwnedDnas, DnaId) then
			return
		end
		local ItmData = ClientDataStorageMdl.Bag_Item[DnaId]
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
		if DnaId > dt.Equipments.BestDna then
			dt.Equipments.BestDna = DnaId
		end
		table.insert(dt.Equipments.OwnedDnas, DnaId)
		PurchaseResult = true		
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
		return
	end)
	return PurchaseResult
end