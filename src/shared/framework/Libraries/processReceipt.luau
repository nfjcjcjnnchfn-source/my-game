local main = {}

local systemsConfig = {
	["ATM System"] = {
		category = "money";
		updateBalance = true;
	},
	["Shop System"] = {
		category = "money";
		updateBalance = true;
	},
	["Advanced MDT/CAD System"] = {
		category = "bail";
		bailEventName = "bailServer";
	},
	["Arrest System"] = {
		category = "bail";
		bailEventName = "bailServer";
	},
}

local activeSystems = {}
local productFunctions = {}

-- || CORE || --

local function findInTable(tbl, keyToFind)
	for key, value in pairs(tbl) do
		if key == keyToFind then
			return value
		elseif type(value) == "table" then
			local found = findInTable(value, keyToFind)
			if found ~= nil then
				return found
			end
		end
	end
	return nil
end

local function detectActiveSystems(framework)
	for systemName, config in pairs(systemsConfig) do
		local system = framework.getSystemCompatibility(systemName)
		if system then
			local systemConfigModule = framework.find(system, "Config")
			if systemConfigModule then
				local systemConfigData = require(systemConfigModule)

				if config.category == "money" and config.updateBalance then
					local productIds = findInTable(systemConfigData, "productIds")
					if productIds then
						config.products = productIds
					else
						warn(`No productIds found in Config for system: {systemName}`)
					end
				elseif config.category == "bail" then
					local productId = findInTable(systemConfigData, "productId")
					if productId then
						config.productId = productId
					else
						warn(`No productId found in Config for system: {systemName}`)
					end
				end

				activeSystems[systemName] = config
			else
				warn(`Config module not found for system: {systemName}`)
			end
		end
	end
end

local function setupProductFunctions(framework)
	for systemName, config in pairs(activeSystems) do
		if config.category == "money" and config.updateBalance and config.products then
			for productId, cashAmount in pairs(config.products) do
				productFunctions[productId] = function(player)
					local economyData = framework.getPlayerEconomy(player)
					if economyData then
						local bank = economyData.bank
						if bank then
							framework.notificationEvent(player, "client", "Purchase successful", `+{framework.addComma(cashAmount)}.`, 3, "success")
							bank.Value = bank.Value + cashAmount
							return true
						else
							framework.notificationEvent(player, "client", "Purchase failed", `Bank value not found.`, 3, "error")
							warn(`Bank value not found for player: {player.Name}`)
							return false
						end
					else
						framework.notificationEvent(player, "client", "Purchase failed", `Failed to get player economy.`, 3, "error")
						warn(`Failed to get player economy for player: {player.Name}`)
						return false
					end
				end
			end
		elseif config.category == "bail" and config.productId then
			local productId = config.productId
			local bailEventName = config.bailEventName

			productFunctions[productId] = function(player)
				local system = framework.getSystemCompatibility(systemName)
				local eventsFolder = framework.find(system, "Events")
				local bailEvent = eventsFolder and eventsFolder:FindFirstChild(bailEventName)
				if bailEvent then
					framework.notificationEvent(player, "client", "Bailed", `Your bail has been paid.`, 3, "success")
					
					if systemName == "Advanced MDT/CAD System" then
						local JailTimeVal = framework.find(player, "mdt/Jail Time", true)
						if not JailTimeVal or JailTimeVal.Value <= 0 then return end
						task.wait(3)
						JailTimeVal.Value = 0
					elseif systemName == "Arrest System" then
						local JailTimeVal = framework.find(player, "arrest/Jail Time", true)
						if not JailTimeVal or JailTimeVal.Value <= 0 then return end
						task.wait(3)
						JailTimeVal.Value = 0
					end
					return true
				else
					warn(`Bail event not found for system: {systemName}`)
					return false
				end
			end
		else
			warn(`No valid product data found for system: {systemName}`)
		end
	end
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(framework)
	local marketplaceService = framework.useService("MarketplaceService")

	detectActiveSystems(framework)
	setupProductFunctions(framework)

	marketplaceService.ProcessReceipt = function(receiptInfo)
		local player = framework.useService("Players"):GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local handler = productFunctions[receiptInfo.ProductId]
		if not handler then
			warn(`Process Receipt Error - No handler found for ProductId: {receiptInfo.ProductId}`)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		local success, result = pcall(handler, player)
		if success and result then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		else
			warn(`Process Receipt Error - Failed to process purchase for ProductId: {receiptInfo.ProductId} Player: {player.Name}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
end

function main.initiate()

end

return main