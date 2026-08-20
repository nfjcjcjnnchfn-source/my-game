local main = {}

local framework
local cachedEconomyConfig = nil

-- || LIBRARY FUNCTIONS || --

local function defaultEconomy(player)
	local defaultEconomy = require(script.defaultEconomy)
	defaultEconomy.initialize(player, framework)
end

local function getEconomyConfig()
	if not cachedEconomyConfig then
		local config, err = framework.economySetup()
		cachedEconomyConfig = config
		if not cachedEconomyConfig then
			warn(`Economy Setup Error: {err}`)
			warn(`URBAN STUDIOS - Economy System Failed to Load`)
			warn("URBAN STUDIOS - Please verify your 'economyConfig' has the same values in all of your Config scripts.")
		end
	end
	return cachedEconomyConfig
end

local function onPlayerAdded(player)
	local config = getEconomyConfig()
	if not config then
		defaultEconomy(player)
		return
	end

	local dataFolder = Instance.new("Folder")
	dataFolder.Name = config.visibleLeaderstats and "leaderstats" or "Leaderstats"
	dataFolder.Parent = player

	local walletValue = Instance.new("IntValue")
	walletValue.Name = config.leaderstatWalletName
	walletValue.Parent = dataFolder

	local bankValue = Instance.new("IntValue")
	bankValue.Name = config.leaderstatBankName
	bankValue.Parent = dataFolder

	local dataStoreService = framework.useService("DataStoreService")
	local playerDataStore = dataStoreService:GetDataStore("PlayerEconomyData")

	local success, data = pcall(function()
		return playerDataStore:GetAsync(`{player.UserId}`)
	end)

	if success and data then
		walletValue.Value = data.wallet or config.startingMoney
		bankValue.Value = data.bank or 0
	else
		if not success then
			warn(`URBAN STUDIOS - Failed to Load Data for {player.Name}: {data}`)
		end
		walletValue.Value = config.startingMoney
		bankValue.Value = 0
	end

	print(`URBAN STUDIOS - Economy System Loaded for {player.Name}`)
end

local function onPlayerRemoving(player)
	local config = getEconomyConfig()
	if not config then
		warn(`URBAN STUDIOS - Economy System Failed to Load for {player.Name}`)
		return
	end

	local leaderstats = framework.find(player, "leaderstats") or framework.find(player, "Leaderstats")
	if not leaderstats then
		warn(`URBAN STUDIOS - Leaderstats not found for player: {player.Name}`)
		return
	end

	local walletValue = framework.find(leaderstats, config.leaderstatWalletName, true)
	local bankValue = framework.find(leaderstats, config.leaderstatBankName, true)

	if walletValue and bankValue then
		local dataStoreService = framework.useService("DataStoreService")
		local playerDataStore = dataStoreService:GetDataStore("PlayerEconomyData")

		local success, saveError = pcall(function()
			playerDataStore:UpdateAsync(`{player.UserId}`, function(oldData)
				oldData = oldData or {}
				oldData.wallet = walletValue.Value
				oldData.bank = bankValue.Value
				return oldData
			end)
		end)

		if success then
			print(`URBAN STUDIOS - Data Saved for {player.Name}`)
		else
			warn(`URBAN STUDIOS - Failed to Save Data for {player.Name}: {saveError}`)
		end
	else
		warn(`URBAN STUDIOS - Wallet or Bank value not found for {player.Name}`)
	end
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework)
	framework = _framework
	local players = framework.useService("Players")
	players.PlayerAdded:Connect(function(player)
		onPlayerAdded(player)
	end)

	players.PlayerRemoving:Connect(function(player)
		onPlayerRemoving(player)
	end)

	for _, player in ipairs(players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function main.initiate()
end

return main