local main = {}

local framework
local system
local config
local systemConfig
local economyConfig
local serverFunction
local backgroundFX

local players
local tweenService
local textChatService
local marketplaceService
local player
local character

local UI
local interface
local background
local dashboard
local manage
local interactiveFrames
local addVehicle
local playerVehicles
local serverVehicles
local data
local top

local targetPlayer
local currentTab

local debounce = false
local _debounce = false

-- || UI FUNCTIONS || --

local function uiPosition(action)
	local positions = {
		close = UDim2.new(0.5, 0, -0.5, 0),
		open = UDim2.new(0.5, 0, 0.5, 0)
	}
	local targetPosition = positions[action]
	if targetPosition then
		background:TweenPosition(targetPosition, Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.6, false)
	end
end

local function searchFromText(textBox, frameDisplay)
	local search = textBox.Text:lower()
	if search == "" then
		for _, frame in pairs(frameDisplay:GetChildren()) do
			if frame:IsA("Frame") or frame:IsA("TextButton") or frame:IsA("TextLabel") then
				frame.Visible = true
			end
		end
		return
	end

	for _, frame in pairs(frameDisplay:GetChildren()) do
		if frame:IsA("Frame") or frame:IsA("TextButton") or frame:IsA("TextLabel") then
			local result = frame.Name:lower()
			frame.Visible = result:find(search) ~= nil
		end
	end
end

local function back()
	if _debounce then return end
	_debounce = true
	manage.Visible = false
	top.back.Visible = false
	dashboard.Visible = true
	task.wait(0.5)
	_debounce = false
end

local function closeUI()
	if _debounce then return end
	_debounce = true
	backgroundFX.setBackgroundFX(framework, false)
	uiPosition("close")
	task.wait(1)
	_debounce = false
end

-- | CONSOLE ACTIONS | --

local function ownCheck(vehicle, serverPlayer)
	return serverFunction:InvokeServer("targetCheck", serverPlayer)[vehicle.Name]
end

local function processAction(action, serverPlayer, vehicle)
	local response = serverFunction:InvokeServer(
		action,
		serverPlayer,
		(action == "add" or action == "remove") and vehicle or nil
	)
	
	if response then
		updateFrames(serverPlayer)
	end
end

function updateFrames(serverPlayer)
	local serverVehDisplay = serverVehicles.vehiclesDisplay
	local playerVehDisplay = playerVehicles.vehiclesDisplay
	local addVehDisplay = addVehicle.vehiclesDisplay
	local vehCount = 0
	
	for _, display in ipairs({serverVehDisplay, playerVehDisplay, addVehDisplay}) do
		for _, template in ipairs(display:GetChildren()) do
			if template:IsA("Frame") then
				template:Destroy()
				vehCount = 0
			end
		end
	end

	for _, teamFolder in pairs(system.Assets:GetChildren()) do
		if teamFolder:IsA("Folder") then
			for _, vehicle in pairs(framework.find(teamFolder, "vehicles"):GetChildren()) do
				if vehicle:IsA("Model") and framework.find(vehicle, "vehConfig") then
					local vehConfig = require(framework.find(vehicle, "vehConfig")).vehicleConfig
					local template = serverVehDisplay.template.vehName:Clone()
					
					template.Name = vehicle.Name
					template.vehName.Text = vehicle.Name
					template.vehTeam.Text = teamFolder.Name
					template.vehType.Text = vehConfig.category
					template.vehPrice.Text = `{config.economyConfig.currencySymbol}{framework.addComma(vehConfig.price)}`
					
					template.Parent = serverVehDisplay
					template.Visible = true
					
					if ownCheck(vehicle, serverPlayer) then
						template.owned.Visible = true
						vehCount += 1
						
						local template = playerVehDisplay.template.vehName:Clone()
						local passEnabled = vehConfig.gamepass.enabled
						local groupEnabled = vehConfig.group.enabled

						if passEnabled then
							local success, result = pcall(function()
								return framework.useService("MarketplaceService"):UserOwnsGamePassAsync(serverPlayer.UserId, vehConfig.gamepass.id)
							end)
							if success and result then
								template.exclusive.Text = "GAMEPASS"
							end
						end

						if groupEnabled then
							for groupId, allowedRanks in pairs(vehConfig.group.whitelisted) do
								local rank = serverPlayer:GetRankInGroup(groupId)
								if table.find(allowedRanks, rank) then
									template.exclusive.Text = "GROUP"
									break
								end
							end
						end
						
						template.Name = vehicle.Name
						template.vehName.Text = vehicle.Name
						template.vehType.Text = vehConfig.category
						template.vehPrice.Text = `{config.economyConfig.currencySymbol}{framework.addComma(vehConfig.price)}`
						
						template.delete.Activated:Connect(function()
							processAction("remove", serverPlayer, vehicle)
						end)
						
						template.Parent = playerVehDisplay
						template.Visible = true
					else
						local template = addVehDisplay.template.vehName:Clone()

						template.Name = vehicle.Name
						template.vehName.Text = vehicle.Name
						template.vehTeam.Text = teamFolder.Name
						template.vehBrand.Text = vehConfig.brand
						template.vehType.Text = vehConfig.category
						
						template.add.Activated:Connect(function()
							processAction("add", serverPlayer, vehicle)
						end)
						
						template.Parent = addVehDisplay
						template.Visible = true
					end
				else
					warn("URBAN STUDIOS - Vehicle Admin Warning: vehicle must be a Model with 'vehConfig' inside.")
				end
			end
		end
	end
	
	data.ownedCount.Text = vehCount
	manage.vehicleCount.Text = `{vehCount} vehicle(s) owned`
	
	addVehicle.CanvasSize = UDim2.new(0, 0, 0, addVehDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
	playerVehicles.CanvasSize = UDim2.new(0, 0, 0, playerVehDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
	serverVehicles.CanvasSize = UDim2.new(0, 0, 0, serverVehDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
end

function loadPlayerData()
	manage.Visible = true
	top.back.Visible = true
	dashboard.Visible = false
	
	local wallet
	local bank
	local total
	local serverPlayer = targetPlayer
	
	local economyData, errorMessage = framework.getPlayerEconomy(serverPlayer)
	if economyData then
		wallet = economyData.wallet
		bank = economyData.bank
		total = wallet.Value + bank.Value
	else
		warn(`Vehicle Admin - Error: {errorMessage}`)
	end
	
	data.playerName.Text = serverPlayer.Name
	data.displayName.Text = `@{serverPlayer.DisplayName}`
	data.totalBalance.Text = `{config.economyConfig.currencySymbol}{framework.addComma(total)}`
	updateFrames(serverPlayer)
end

function loadPlayers()
	local playerCount = 0
	local activePlayers = dashboard.activePlayers
	local playerDisplay = activePlayers.playerDisplay
	
	for _, template in pairs(playerDisplay:GetChildren()) do
		if template:IsA("Frame") then
			template:Destroy()
			playerCount = 0
		end
	end
	
	for _, serverPlayer in pairs(players:GetPlayers()) do
		local template = playerDisplay.template.playerName:Clone()
		playerCount += 1
		
		template.Name = serverPlayer.Name
		template.playerName.Text = serverPlayer.Name
		template.displayName.Text = `@{serverPlayer.DisplayName}`
		
		template.manage.Activated:Connect(function()
			targetPlayer = serverPlayer
			loadPlayerData()
		end)
		
		template.Visible = true
		template.Parent = playerDisplay
	end
	
	dashboard.playerCount.Text = `{playerCount} player(s)`
	
	activePlayers.CanvasSize = UDim2.new(0, 0, 0, playerDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework, _system)
	system = _system
	framework = _framework
	config = require(system.Config)
	systemConfig = config.systemConfig
	economyConfig = config.economyConfig
	backgroundFX = framework.getLibrary("backgroundFX")
	serverFunction = framework.find(system.Functions, "vehicleServer")

	players = framework.useService("Players")
	tweenService = framework.useService("TweenService")
	textChatService = framework.useService("TextChatService")
	player = players.LocalPlayer
	
	UI = framework.find(player.PlayerGui, script.Name, true)
	if not UI then return end

	interface = UI.Interface
	background = interface.background
	dashboard = background.dashboard
	manage = background.manage
	top = background.top
	data = manage.data
	
	interactiveFrames = manage.interactiveFrames
	addVehicle = interactiveFrames.addVehicle
	playerVehicles = interactiveFrames.playerVehicles
	serverVehicles = interactiveFrames.serverVehicles
	currentTab = playerVehicles
	
	loadPlayers()
	
	background.Position = UDim2.new(0.5, 0, -0.5, 0)
	
	data.interactions.wipe.Activated:Connect(function()
		if debounce then return end
		debounce = true
		processAction("wipe", targetPlayer)
		task.wait(1.5)
		debounce = false
	end)
	
	local invisibleButton
	for _, btn in ipairs(data.interactions:GetChildren()) do
		if btn:IsA("TextButton") and not btn.Visible then
			invisibleButton = btn
			break
		end
	end

	for _, button in ipairs(data.interactions:GetChildren()) do
		if button:IsA("TextButton") then
			button.Activated:Connect(function()
				if button.Name ~= "wipe" then
					if invisibleButton then
						invisibleButton.Visible = true
					end
					button.Visible = false
					invisibleButton = button
				end
				if button:GetAttribute("toFrame") then
					local toTabFrame = framework.find(interactiveFrames, button:GetAttribute("toFrame"))
					currentTab.Visible = false
					toTabFrame.Visible = true
					currentTab = toTabFrame
				end
			end)
		end
	end
	
	textChatService.SendingMessage:Connect(function(message)
		local message = message.Text
		for index, command in pairs(systemConfig.adminConsole.commands) do
			if string.lower(message) == string.lower(command) then
				backgroundFX.setBackgroundFX(framework, true, -0.5, 6)
				uiPosition("open")
			end
		end
	end)
	
	players.PlayerAdded:Connect(function()
		loadPlayers()
	end)

	players.PlayerRemoving:Connect(function()
		loadPlayers()
	end)
	
	top.back.Activated:Connect(back)
	top.exit.Activated:Connect(closeUI)
	top.search.searchBox.Changed:Connect(function() searchFromText(top.search.searchBox, dashboard.activePlayers.playerDisplay) end)
end

function main.initiate()
end

return main