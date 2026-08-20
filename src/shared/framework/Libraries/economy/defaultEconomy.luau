local main = {}

function main.initialize(player, framework)
	warn(`URBAN STUDIOS - Loading Default Economy System`)

	local dataFolder = Instance.new("Folder", player)
	dataFolder.Name = "leaderstats"

	local walletValue = Instance.new("IntValue", dataFolder)
	walletValue.Name = "Wallet"

	local bankValue = Instance.new("IntValue", dataFolder)
	bankValue.Name = "Bank"

	warn(`URBAN STUDIOS - Default Economy System Loaded`)
end

function main.initiate()

end

return main