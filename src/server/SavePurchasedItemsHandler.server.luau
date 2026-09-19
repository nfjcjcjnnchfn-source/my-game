local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local purchasedItemsDataStore = DataStoreService:GetDataStore("PurchasedItems")

game.ReplicatedStorage.SavePurchasedItems.OnServerEvent:Connect(function(player, itemName)
	local success, errorMessage = pcall(function()
		local purchasedItems = purchasedItemsDataStore:GetAsync(player.UserId) or {}
		if not table.find(purchasedItems, itemName) then
			table.insert(purchasedItems, itemName)
			purchasedItemsDataStore:SetAsync(player.UserId, purchasedItems)
		end
	end)
	if not success then
		warn("Failed to save purchased item: " .. errorMessage)
	end
end)

