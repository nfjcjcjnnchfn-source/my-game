-- || SERVICES || --

local framework = {
	services = {
		["Chat"] = game:GetService("Chat"),
		["Teams"] = game:GetService("Teams"),
		["Debris"] = game:GetService("Debris"),
		["Players"] = game:GetService("Players"),
		["Lighting"] = game:GetService("Lighting"),
		["RunService"] = game:GetService("RunService"),
		["GuiService"] = game:GetService("GuiService"),
		["StarterGui"] = game:GetService("StarterGui"),
		["TextService"] = game:GetService("TextService"),
		["HttpService"] = game:GetService("HttpService"),
		["GroupService"] = game:GetService("GroupService"),
		["TweenService"] = game:GetService("TweenService"),
		["SoundService"] = game:GetService("SoundService"),
		["ServerStorage"] = game:GetService("ServerStorage"),
		["ReplicatedFirst"] = game:GetService("ReplicatedFirst"),
		["TeleportService"] = game:GetService("TeleportService"),
		["ContentProvider"] = game:GetService("ContentProvider"),
		["TextChatService"] = game:GetService("TextChatService"),
		["DataStoreService"] = game:GetService("DataStoreService"),
		["UserInputService"] = game:GetService("UserInputService"),
		["MessagingService"] = game:GetService("MessagingService"),
		["VoiceChatService"] = game:GetService("VoiceChatService"),
		["ReplicatedStorage"] = game:GetService("ReplicatedStorage"),
		["CollectionService"] = game:GetService("CollectionService"),
		["MarketplaceService"] = game:GetService("MarketplaceService"),
		["MemoryStoreService"] = game:GetService("MemoryStoreService"),
		["ServerScriptService"] = game:GetService("ServerScriptService"),
		["ContextActionService"] = game:GetService("ContextActionService"),
		["ProximityPromptService"] = game:GetService("ProximityPromptService"),
	},
}

-- || FRAMEWORK FUNCTIONS || --

function framework.find(parent: Instance, path: string, output: boolean)
	--if not output then output = true end
	local pathParts = string.split(path, "/")
	local instance = parent

	for _, pathPart in pathParts do
		local child = instance:FindFirstChild(pathPart)
		if child == nil then
			if output then
				warn(`Failed to find {pathPart} in {instance:GetFullName()} (full path: {path})`)
			end
			return nil
		end
		instance = child
	end
	return instance
end

function framework.findByClass(parent: Instance, class: string, output: boolean)
	--if not output then output = true end
	local instance = parent
	local child = instance:FindFirstChildOfClass(class)

	if child == nil then
		if output then
			warn(`Failed to find instance by {class} in {instance:GetFullName()}`)
		end
	end
	instance = child

	return instance
end

local function initializeModule(moduleInstance, module, ...)
	local otherArgs = {...}
	if module.FrozenFunctions and table.find(module.FrozenFunctions, "initialize") then return end

	if type(module) == "table" and module.initialize then		
		local success, err = pcall(function()

			if otherArgs[1] == true and otherArgs[2] then
				module.initialize(framework, otherArgs[2])
			else
				module.initialize(framework)
			end			
		end)

		if not success then
			local systemName = moduleInstance.Parent.Parent.Name
			warn(`{systemName}: {moduleInstance.Name} had an error while initializing: {err}`)
		end
	end	
end

local function initiateModule(moduleInstance, module, ...)
	local otherArgs = {...}
	if module.FrozenFunctions and table.find(module.FrozenFunctions, "initiate") then return end

	if type(module) == "table" and module.initiate then
		local success, err = pcall(function()
			if otherArgs[1] == true and otherArgs[2] then
				module.initiate(framework, otherArgs[2])
			else
				module.initiate(framework)
			end			
		end)

		if not success then
			local systemName = moduleInstance.Parent.Parent.Name
			warn(`{systemName}: {moduleInstance.Name} had an error while initiating: {err}`)
		end
	end	
end

local function getCompatibilityType()
	if framework.services.GuiService:IsTenFootInterface() then
		return "XBOX"
	elseif framework.services.UserInputService.TouchEnabled and not framework.services.UserInputService.MouseEnabled then
		return "Mobile"
	else
		return "PC"
	end
end

function framework.useService(serviceLookup)
	local service = framework.services[serviceLookup]
	if not service then
		warn(`URBAN STUDIOS - useService Warning: Service '{serviceLookup} not found'`)
		return false
	end
	return service
end

local Systems = framework.find(script, "Systems", true)
local Libraries = framework.find(script, "Libraries", true)
local globalEvents = framework.find(script, "Global Events", true)
local uiRemoveEvent = framework.find(globalEvents, "uiRemove", true)

local systemsChildren = Systems and Systems:GetChildren()
local librariesChildren = Libraries and Libraries:GetChildren()

local economyConfig = {}
local systemsConfig = {}
local baseConfig = nil

local didSetup = false

local CLONE_TARGETS = {
	["ReplicatedStorage"] = true,
	["ServerStorage"] = true,
}

local function sortedByName(children)
	local list = {}
	for _, child in ipairs(children) do
		table.insert(list, child)
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

local function runParallel(thunks)
	local total = #thunks
	if total == 0 then return end
	local completed = 0
	for _, thunk in ipairs(thunks) do
		task.spawn(function()
			pcall(thunk)
			completed += 1
		end)
	end
	while completed < total do
		task.wait()
	end
end

function framework.setup()
	if didSetup then return end
	didSetup = true

	local existingSystems = {}

	local function safeInit(modSource, isSystem, extra)
		local success, modTable = pcall(require, modSource)
		if not success then
			warn(`Failed to require module: {modSource.Name}`)
			return nil
		end
		initializeModule(modSource, modTable, isSystem, extra)
		initiateModule(modSource, modTable, isSystem, extra)
		return modTable
	end

	local function processLibraryModule(module)
		safeInit(module, false, nil)
	end

	local function processSystem(system, isClient)
		if not system:IsA("Folder") then return end

		local side = isClient and "Client" or "Server"
		local functionality = framework.find(system, `Core/{side}`, true)
		if not functionality then
			warn(`Functionality module not found at path Core/{side} inside system: '{system.Name}'`)
			return
		end

		local components = {"Core", "Guis", "Events", "Assets", "Config", "Storage", "Functions"}
		local allSystem = {}
		for _, compName in ipairs(components) do
			allSystem[compName] = framework.find(system, compName, true)
		end

		local funcMod = safeInit(functionality, true, allSystem)
		if not funcMod then return end

		table.insert(existingSystems, system.Name)
		if allSystem.Config and allSystem.Config:IsA("ModuleScript") then
			local cfg = require(allSystem.Config)
			table.insert(systemsConfig, { systemName = system.Name, systemConfig = cfg })
		else
			warn(`Invalid Config for '{system.Name}'`)
		end

		if not isClient then
			print(`System Loaded: {system.Name}`)
		end
	end

	local runService = framework.services.RunService
	local isClient = runService:IsClient()
	local isServer = not isClient

	if isClient then
		local libTasks = {}
		for _, module in ipairs(sortedByName(librariesChildren)) do
			if module:IsA("ModuleScript") and module:HasTag("client") then
				table.insert(libTasks, function()
					processLibraryModule(module)
				end)
			end
		end
		runParallel(libTasks)

		local systemTasks = {}
		for _, clientSystem in ipairs(sortedByName(systemsChildren)) do
			table.insert(systemTasks, function()
				processSystem(clientSystem, true)
			end)
		end
		runParallel(systemTasks)

		print("URBAN STUDIOS - Client Framework Loaded")

	elseif isServer then
		local libTasks = {}
		for _, module in ipairs(sortedByName(librariesChildren)) do
			if module:IsA("ModuleScript") and not module:HasTag("client") then
				table.insert(libTasks, function()
					processLibraryModule(module)
					for serviceName, service in pairs(framework.services) do
						if CLONE_TARGETS[serviceName] then
							local folder = module:FindFirstChild(serviceName)
							if folder and folder:IsA("Folder") then
								for _, item in ipairs(folder:GetChildren()) do
									if not service:FindFirstChild(item.Name) then
										item:Clone().Parent = service
									end
								end
							end
						end
					end
				end)
			end
		end
		runParallel(libTasks)

		local systemTasks = {}
		for _, serverSystem in ipairs(sortedByName(systemsChildren)) do
			table.insert(systemTasks, function()
				processSystem(serverSystem, false)
			end)
		end
		runParallel(systemTasks)

		print("URBAN STUDIOS - Server Framework Loaded")
	end
end

-- || SYSTEMS FUNCTIONS || --

function framework.addComma(int)
	local left, num, right = string.match(int, "^(%D*%d)(%d*)(.-)$")
	return left..num:reverse():gsub("(%d%d%d)", "%1,"):reverse()..right
end

function framework.economySetup()
	for _, system in ipairs(systemsConfig) do
		if system.systemConfig.economyConfig then
			if not baseConfig then
				baseConfig = system.systemConfig.economyConfig
			else
				for key, value in pairs(system.systemConfig.economyConfig) do
					if baseConfig[key] ~= value then
						economyConfig = {true}
						return nil, `Economy Config Mismatch found in: {system.systemName} for key: {key}`
					end
				end
			end
		end
	end
	economyConfig = {false, baseConfig}
	return baseConfig
end

function framework.getPlayerEconomy(player: Player)
	if player.Parent ~= framework.useService("Players") then
		warn("URBAN STUDIOS - Economy Warning: Player not found in Players Service")
		return nil
	end

	local startTime = os.clock()
	while next(economyConfig) == nil and os.clock() - startTime < 5 do
		task.wait(0.1)
	end

	if next(economyConfig) == nil then
		warn("URBAN STUDIOS - Economy Warning: Economy configuration is still empty after waiting")
		return nil
	end

	local wallet, bank
	local leaderstatsContainerName = economyConfig[1] and "leaderstats" 
		or (economyConfig[2].visibleLeaderstats and "leaderstats" or "Leaderstats")

	if economyConfig[1] then
		wallet = framework.find(player, `{leaderstatsContainerName}/wallet`)
		bank = framework.find(player, `{leaderstatsContainerName}/bank`)
	else
		wallet = framework.find(player, `{leaderstatsContainerName}/{economyConfig[2].leaderstatWalletName}`)
		bank = framework.find(player, `{leaderstatsContainerName}/{economyConfig[2].leaderstatBankName}`)
	end

	if wallet and bank then
		return {wallet = wallet, bank = bank}
	else
		warn(`URBAN STUDIOS - Economy Error: Failed to find wallet/bank inside {player.Name}`)
		return nil
	end
end

function framework.getLibrary(libraryLookup: string)
	for _, library in ipairs(Libraries:GetChildren()) do
		if library:IsA("ModuleScript") and library.Name == libraryLookup then
			return require(library)
		end
	end
	warn(`URBAN STUDIOS - Library not found: {libraryLookup}`)
	return nil
end

function framework.getSystemConfig(systemLookup: string)
	for _, system in ipairs(Systems:GetChildren()) do
		if system:IsA("Folder") and system.Name == systemLookup then
			return require(framework.find(system, "Config"))
		end
	end
	warn(`URBAN STUDIOS - System not found: {systemLookup}`)
	return nil
end

function framework.getSystemCompatibility(systemLookup: string)
	for _, system in ipairs(Systems:GetChildren()) do
		if system:IsA("Folder") and system.Name == systemLookup then
			return system
		end
	end
	return nil, `System not found: {systemLookup}`
end

function framework.replicateUI(player: Player, systemGuis: Instance, uiLookup: string)
	if uiLookup == "all" then
		for _, systemUI in ipairs(systemGuis:GetChildren()) do
			if systemUI:IsA("ScreenGui") then
				systemUI:Clone().Parent = player.PlayerGui
			end
		end
	else
		if not framework.find(player.PlayerGui, uiLookup) then
			local uiToReplicate = framework.find(systemGuis, uiLookup, false)
			if uiToReplicate then
				local replicatedUI = uiToReplicate:Clone()
				replicatedUI.Parent = player.PlayerGui
				return replicatedUI
			else
				warn(`URBAN STUDIOS - Failed to replicate UI: {uiLookup}`)
			end
		end
	end
end

function framework.checkUI(player: Player, uiLookup: string, system, callback)
	local playerGui = framework.find(player, "PlayerGui")

	for _, child in ipairs(playerGui:GetChildren()) do
		if child:IsA("ScreenGui") and child.Name == uiLookup then
			callback(framework, system)
			return
		end
	end

	playerGui.ChildAdded:Connect(function(child)
		if child:IsA("ScreenGui") and child.Name == uiLookup then
			callback(framework, system)
		end
	end)
end

function framework.uiRemoval(player: Player, ui: string, output: boolean)
	local playerGui = player.PlayerGui
	local uiToRemove = framework.find(playerGui, ui)

	if uiToRemove and uiToRemove:IsA("ScreenGui") then
		task.spawn(function()
			task.wait(0.7)
			uiToRemove:Destroy()
		end)
	elseif not uiToRemove and output then
		warn(`URBAN STUDIOS - Failed to remove UI: {ui}`)
	end
end

function framework.removeUI(player: Player, _type: string, ui: string, output: boolean)
	if _type == "server" then
		framework.uiRemoval(player, ui, output)
	elseif _type == "client" then
		uiRemoveEvent:FireServer(ui)
	end
end

function framework.checkEquipped(player: Player, system, toolLookup: string, callback, uiRemoval)
	player.CharacterAdded:Connect(function(character)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == toolLookup then --framework.findByClass(character, "Tool", false)
				callback(framework, system, child)
			end
		end)

		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") and child.Name == toolLookup and uiRemoval then
				framework.removeUI(player, "server", uiRemoval)
			end
		end)
	end)
end

function framework.notificationEvent(player: Player, _type: string, title: string, description: string, duration: number, color: Color3)
	local system = framework.getSystemCompatibility("Notification System")

	if system then
		local notificationEvent = framework.find(system.Events, "notification")
		if _type == "client" then
			notificationEvent:FireClient(player, framework.useService("Players"), title, description, duration, color)
		elseif _type == "server" then
			notificationEvent:FireAllClients(framework.useService("Players"), title, description, duration, color)
		end
	end
end

function framework.postWebhook(webhook, fieldsData, username, author, footer, rolePing)
	local function buildFields(fieldsData)
		local fields = {}
		for _, field in ipairs(fieldsData) do
			table.insert(fields, {
				name = `**{field.name}**`,
				value = field.value,
				inline = field.inline or false
			})
		end
		return fields
	end

	local embed = {
		author = { name = author },
		fields = buildFields(fieldsData),
		color = 0xc0c0c0,
		-- Red: 11862016
		footer = { text = footer }
	}

	local payload = {
		username = username,
		embeds = { embed }
	}

	if rolePing then
		payload.content = `<@&{rolePing}>`
	end

	local success, errorMessage = pcall(function()
		framework.useService("HttpService"):PostAsync(webhook, framework.useService("HttpService"):JSONEncode(payload))
	end)

	if not success then
		warn(`URBAN STUDIOS - Failed to post webhook: {errorMessage}`)
	end
end

-- || GENERAL USAGE || --

if framework.services.RunService:IsServer() then
	uiRemoveEvent.OnServerEvent:Connect(function(player: Player, ui: string)
		framework.uiRemoval(player, ui)
	end)
end

return framework