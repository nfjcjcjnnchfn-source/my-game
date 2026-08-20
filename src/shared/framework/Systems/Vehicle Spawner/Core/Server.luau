local main = {}

local teams
local players
local framework
local dataStoreService
local marketplaceService
local proximityPromptService
local find, postWebhook, notificationEvent, getSystemCompatibility

local guis
local assets
local config
local mdtSystem
local dataConfig
local systemConfig
local economyConfig

local spawners
local vehicleData
local savedVehicles
local activeVehicles

local playerVehicles = {}
local vehiclesStorage = {}

-- || SYSTEM FUNCTIONS || --

local function updatePlateData(player: Player)
	if mdtSystem then
		local mdtServer = require(find(mdtSystem, "Core/Server"))
		mdtServer.plateSetup(player, framework)
	end
end

local function rgbToBrickColor(r, g, b)
	local color3 = Color3.fromRGB(r, g, b)
	local brickColor = BrickColor.new(color3)
	return brickColor
end

local function parseRGB(colorString)
	local r, g, b = string.match(colorString, "(%d+),(%d+),(%d+)")
	return tonumber(r), tonumber(g), tonumber(b)
end

local function whitelistCheck(player)
	local systemConfig = config.systemConfig.adminConsole
	
	for _, user in pairs(systemConfig.whitelist.users.whitelisted or {}) do
		if player.Name == user or player.DisplayName == user or player.UserId == user then
			return true
		end
	end

	for groupId, requiredRank in pairs(systemConfig.whitelist.groups.whitelisted or {}) do
		if systemConfig.whitelist.groups.enabled and player:GetRankInGroup(groupId) >= requiredRank then
			return true
		end
	end

	return false
end

local function onPlayerAdded(player)
	local data = vehicleData:GetAsync(player.UserId)

	if not data then
		data = {}
	end
	playerVehicles[player] = data
	
	if whitelistCheck(player) then
		framework.replicateUI(player, guis, "vehicleAdminUI")
	end
end

local function onPlayerRemoving(player)
	playerVehicles[player] = nil

	for _, vehicleModel in pairs(activeVehicles:GetChildren()) do
		if vehicleModel:IsA("Model") and vehicleModel:GetAttribute("owner") == player.Name then
			vehicleModel:Destroy()
		end
	end
end

local function promptTriggered(prompt, player)
	if prompt.Name ~= spawnerPromptName then return end

	local promptSpanwer = prompt.Parent.Name
	local shopExists = find(assets, promptSpanwer, true)

	if not shopExists then
		warn(`URBAN STUDIOS - Vehicle Spawner Error: {promptSpanwer} not found.`)
		notificationEvent(player, "client", "Setup error", "Please contact a game developer.", 3, "error")
		return
	end

	local config = require(find(assets, `{promptSpanwer}/dealershipConfig`))
	local dealershipConfig = config.dealershipConfig

	if dealershipConfig.whitelist and dealershipConfig.whitelist.enabled then
		local playerTeam = player.Team and player.Team.Name
		if not playerTeam or not table.find(dealershipConfig.whitelist.teams, playerTeam) then
			notificationEvent(player, "client", "Access denied", `You are not allowed to access {promptSpanwer}.`, 3, "error")
			return
		end
	end

	local replicatedUI = framework.replicateUI(player, guis, spawnerUIName)
	if replicatedUI then
		replicatedUI:SetAttribute("dealer", promptSpanwer)
	end
end

local function getPlayerVehicleData(player)
	local data = playerVehicles[player]
	if data then
		return data
	end
	
	local fetchedData = vehicleData:GetAsync(player.UserId) or {}
	playerVehicles[player] = fetchedData
	return fetchedData
end

-- | VEHICLE PURCHASE | --

local function vehiclePurchase(player, vehicle)
	local dealershipConfig = require(find(assets, `{player.Team.Name}/dealershipConfig`)).dealershipConfig
	
	if not vehicle then
		warn("URBAN STUDIOS - Vehicle Spawner Warning: No vehicle has been selected for purchase.")
		notificationEvent(player, `client`, `Purchase Failed`, `Failed to purchase.`, 3, `error`)
		return false
	end

	local data = getPlayerVehicleData(player)
	
	if data[vehicle.Name] then
		notificationEvent(player, `client`, `Purchase Failed`, `You already own {vehicle.Name}.`, 3, `error`)
		return false
	end
	
	for _, tableData in pairs(vehiclesStorage) do
		if find(tableData.vehicles, vehicle.Name) then
			local vehConfig = require(find(vehicle, "vehConfig")).vehicleConfig
			local vehStats = require(find(vehicle, "vehConfig")).vehicleStats
			local economyData = framework.getPlayerEconomy(player)
			
			if economyData  then
				local passEnabled = vehConfig.gamepass.enabled
				local groupEnabled = vehConfig.group.enabled

				local passOk = false
				local groupOk = false

				if passEnabled then
					local success, ownsPass = pcall(function()
						return framework.useService("MarketplaceService"):UserOwnsGamePassAsync(player.UserId, vehConfig.gamepass.id)
					end)
					if success and ownsPass then
						passOk = true
					else
						local marketplaceService = framework.useService("MarketplaceService")
						marketplaceService:PromptGamePassPurchase(player, vehConfig.gamepass.id)
						notificationEvent(player, "client", "Purchase Failed", "You don't own the required game pass.", 3, "warning")
						return false
					end
				end

				if groupEnabled then
					for groupId, allowedRanks in pairs(vehConfig.group.whitelisted) do
						local rank = player:GetRankInGroup(groupId)
						if table.find(allowedRanks, rank) then
							groupOk = true
							break
						end
					end
				end

				if (passEnabled or groupEnabled) and not (passOk or groupOk) then
					notificationEvent(player, "client", "Purchase Failed", "You do not meet the group requirement.", 3, "error")
					return false
				end
				
				local methodBalance = economyData[string.lower(dealershipConfig.purchaseMethod)]
				if not methodBalance then
				warn(`URBAN STUDIOS - Vehicle Spawner Error: Invalid purchase method: {dealershipConfig.purchaseMethod}. \nMake sure it matches one of the following: {economyData.wallet} / {economyData.bank}`)
					notificationEvent(player, "client", "Purchase Failed", `Invalid purchase method.`, 5, "error")
					notificationEvent(player, "client", "Setup Error", "Please contact a game developer.", 5, "error")
					return false
				end
				
				if methodBalance.Value >= vehConfig.price then
					methodBalance.Value -= vehConfig.price

					data[vehicle.Name] = true
					vehicleData:SetAsync(player.UserId, data)
					updatePlateData(player)
					notificationEvent(player, `client`, `Purchase Completed`, `You have purchased {vehicle.Name} for {economyConfig.currencySymbol}{framework.addComma(vehConfig.price)}.`, 3, `success`)
					return {status = "purchased", vehicle = vehicle, vehConfig = vehConfig, vehStats = vehStats, owned = true}
				else
					notificationEvent(player, `client`, `Purchase Failed`, `Not enough money.`, 3, `error`)
					return false
				end
			end
		end
	end
end

-- | VEHICLE SPAWN | --

local function boxesOverlapAABB(cfA: CFrame, sizeA: Vector3, cfB: CFrame, sizeB: Vector3)
	local halfA = sizeA * 0.5
	local halfB = sizeB * 0.5

	local minA = cfA.Position - halfA
	local maxA = cfA.Position + halfA
	local minB = cfB.Position - halfB
	local maxB = cfB.Position + halfB

	if maxA.X < minB.X or minA.X > maxB.X then
		return false
	end
	if maxA.Y < minB.Y or minA.Y > maxB.Y then
		return false
	end
	if maxA.Z < minB.Z or minA.Z > maxB.Z then
		return false
	end

	return true
end

local function getAllPlotsSortedByDistance(player, spawnersFolder)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	
	if not hrp then
		return {}
	end
	
	local playerPos = hrp.Position
	local plotsInfo = {}
	for _, folderLoc in ipairs(spawnersFolder:GetChildren()) do
		if folderLoc:IsA("Folder") and folderLoc.Name == "location" then
			for _, plotPart in ipairs(folderLoc:GetChildren()) do
				if plotPart:IsA("BasePart") then
					local dist = (plotPart.Position - playerPos).Magnitude
					table.insert(plotsInfo, {
						plot = plotPart,
						dist = dist
					})
				end
			end
		end
	end
	table.sort(plotsInfo, function(a, b)
		return a.dist < b.dist
	end)
	return plotsInfo
end

local function isPlotFree(plotPart, activeVehicles)
	local cfP = plotPart.CFrame
	local szP = plotPart.Size

	for _, veh in ipairs(activeVehicles:GetChildren()) do
		if veh:IsA("Model") then
			local cfV, szV = veh:GetBoundingBox()
			if boxesOverlapAABB(cfV, szV, cfP, szP) then
				return false
			end
		end
	end

	return true
end

local function vehicleSpawn(player, vehicle, selectedColor)
	local dealershipConfig = require(find(assets, `{player.Team.Name}/dealershipConfig`)).dealershipConfig
	
	if not vehicle then
		notificationEvent(player, "client", "Spawn Failed", "No vehicle selected.", 3, "error")
		return false
	end
	
	local data = getPlayerVehicleData(player)
	if not data[vehicle.Name] then
		notificationEvent(player, "client", "Spawn Failed", `You do not own {vehicle.Name}.`, 3, "error")
		return false
	end
	
	for _, tableData in pairs(vehiclesStorage) do
		if find(tableData.vehicles, vehicle.Name) then
			local vehConfig = require(find(vehicle, "vehConfig")).vehicleConfig
			local passEnabled = vehConfig.gamepass.enabled
			local groupEnabled = vehConfig.group.enabled
			
			local spawnCategory = string.lower(vehConfig.category or "vehicle")

			for _, existingVehicle in ipairs(activeVehicles:GetChildren()) do
				local savedOwner = existingVehicle:GetAttribute("owner")
				local existingCategory = string.lower(existingVehicle:GetAttribute("category") or "vehicle")

				if savedOwner == player.Name and existingCategory == spawnCategory then
					existingVehicle:Destroy()
				end
			end
			
			local passOk = false
			local groupOk = false
			
			if passEnabled then
				passOk = false
				local success, ownsPass = pcall(function()
					return framework.useService("MarketplaceService"):UserOwnsGamePassAsync(player.UserId, vehConfig.gamepass.id)
				end)
				if success and ownsPass then
					passOk = true
				end
			end
			
			if groupEnabled then
				groupOk = false
				for gId, ranks in pairs(vehConfig.group.whitelisted) do
					local rk = player:GetRankInGroup(gId)
					if table.find(ranks, rk) then
						groupOk = true
						break
					end
				end
			end
			
			if (passEnabled or groupEnabled) and not (passOk or groupOk) then
				notificationEvent(player, "client", "Spawn Failed", "You do not meet pass/group requirement.", 3, "error")
				return false
			end
			
			local spawners = tableData.spawner
			if not spawners then
				warn(`URBAN STUDIOS - Vehicle Spawner Error: No 'spawner' folder found for {player.Team.Name}.`)
				return false
			end
			
			local allPlots = getAllPlotsSortedByDistance(player, spawners)
			if #allPlots == 0 then
				warn(`URBAN STUDIOS - Vehicle Spawner Error: No plots found for {player.Team.Name}.`)
				notificationEvent(player, "client", "Spawn Failed", `No available spawn plot found for {player.Team.Name}.`, 5, "error")
				notificationEvent(player, "client", "Setup Error", "Please contact a game developer.", 5, "error")
				return false
			end
			
			local nearestPlotInfo = allPlots[1]
			local chosenFolder = nearestPlotInfo.plot.Parent
			local plotsInFolder = {}
			
			for _, obj in ipairs(chosenFolder:GetChildren()) do
				if obj:IsA("BasePart") then
					local d = (obj.Position - player.Character.HumanoidRootPart.Position).Magnitude
					table.insert(plotsInFolder, {plot = obj, dist = d})
				end
			end
			
			table.sort(plotsInFolder, function(a, b)
				return a.dist < b.dist
			end)
			
			local chosenPlot = nil
			for _, info in ipairs(plotsInFolder) do
				if isPlotFree(info.plot, activeVehicles) then
					chosenPlot = info.plot
					break
				end
			end
			
			if not chosenPlot then
				notificationEvent(player, "client", "Spawn Failed", "All plots are currently occupied.", 3, "warning")
				return false
			end
			
			local position = chosenPlot.Position
			local orientation = chosenPlot.Orientation
			local playerVehicle = vehicle:Clone()
			playerVehicle:SetAttribute("owner", player.Name)
			playerVehicle:SetAttribute("category", string.lower(vehConfig.category or "vehicle"))
			
			local r, g, b
			local brickColor
			if dealershipConfig.colorChange.enabled then
				if selectedColor then
					r, g, b = parseRGB(selectedColor)
					brickColor = rgbToBrickColor(r, g, b)
					if r and g and b then
						r, g, b = tonumber(r), tonumber(g), tonumber(b)
						for _, part in ipairs(playerVehicle:GetDescendants()) do
							if (part:IsA("BasePart") or part:IsA("MeshPart") or part:IsA("UnionOperation"))
								and string.find(part.Name:lower(), "color")
							then
								part.Color = Color3.fromRGB(r, g, b)
							end
						end
					else
						playerVehicle:Destroy()
						notificationEvent(player, "client", "Select a Color", "Invalid color string.", 3, "warning")
						return false
					end
				else
					playerVehicle:Destroy()
					notificationEvent(player, "client", "Select a Color", "No color selected.", 3, "warning")
					return false
				end
			end
			
			local driveSeat
			for _, part in ipairs(playerVehicle:GetDescendants()) do
				if part:IsA("VehicleSeat") and (part.Name == "DriveSeat" or part.Name == "VehicleSeat" or part.Name == "DriverSeat") then
					driveSeat = part
					break
				end
			end
			
			if not driveSeat then
				warn(`URBAN STUDIOS - Vehicle Spawner Error: No drive seat found in {vehicle.Name}.`)
				notificationEvent(player, "client", "Spawn Failed", `No drive seat found in {vehicle.Name}.`, 5, "error")
				notificationEvent(player, "client", "Setup Error", "Please contact a game developer.", 5, "error")
				playerVehicle:Destroy()
				return false
			end
			
			if framework.getSystemCompatibility("Advanced MDT/CAD System") then
				local plateValue = ""
				local platesFolder = find(player, "mdt/plates")

				if platesFolder then
					for _, plateObj in ipairs(platesFolder:GetChildren()) do
						if plateObj:IsA("StringValue") and plateObj.Name == vehicle.Name then
							plateValue = plateObj.Value
							break
						end
					end
				end

				local plate = Instance.new("StringValue")
				plate.Name = "plate"
				plate.Value = plateValue
				plate.Parent = find(playerVehicle, "vehConfig")
				
				if brickColor then
					local color = Instance.new("StringValue")
					color.Name = "color"
					color.Value = tostring(brickColor)
					color.Parent = find(playerVehicle, "vehConfig")
				end
				
				for _, plate in pairs(playerVehicle:GetDescendants()) do
					if string.lower(plate.Name) == "plate" and find(plate, "plateGui") then
						plate.plateGui.plate.Text = plateValue
					end
				end
			end
			
			--driveSeat.Anchored = true
			playerVehicle.Parent = activeVehicles
			playerVehicle:SetPrimaryPartCFrame(CFrame.new(position) * CFrame.Angles(math.rad(orientation.X), math.rad(orientation.Y), math.rad(orientation.Z)))
			playerVehicle:MakeJoints()
			
			if dealershipConfig.teleport.enabled then
				task.spawn(function()
					task.wait(2)
					local char = player.Character
					if char then
						local hrp = char:FindFirstChild("HumanoidRootPart")
						local hum = char:FindFirstChildOfClass("Humanoid")
						if hrp and hum then
							hrp.CFrame = driveSeat.CFrame
							driveSeat:Sit(hum)
						end
					end
				end)
			end
			
			notificationEvent(player, "client", "Vehicle Spawned", `Spawned {vehicle.Name} successfully.`, 3, "success")
			return {status = "spawned"}
		end
	end
end

-- | VEHICLE ADMIN FUNCTIONS | --

local function addVehicle(player, target, vehicle)
	local data = getPlayerVehicleData(target)
	
	if not data[vehicle.Name] then
		data[vehicle.Name] = true
		vehicleData:SetAsync(player.UserId, data)
		updatePlateData(player)
		
		notificationEvent(player, `client`, `Action successful`, `{vehicle.Name} has been given to {target.Name}.`, 3, `success`)
		notificationEvent(target, `client`, `Vehicle received`, `{player.Name} has given you {vehicle.Name}.`, 3, `warning`)
		
		local fieldsData = {
			{name = "Admin User", value = player.Name, inline = false},
			{name = "Action", value = "Add vehicle", inline = true},
			{name = "Target", value = target.Name, inline = true},
			{name = "Vehicle", value = vehicle.Name, inline = true},
		}

		if systemConfig.adminConsole.webhook.enabled then 
			postWebhook(systemConfig.adminConsole.webhook.url, fieldsData, "Vehicle Admin Console - Logger",  "Vehicle Admin Console Command Executed", "Vehicle Admin Console Log")
		end
		
		return true
	else
		notificationEvent(player, `client`, `Error`, `{target.Name} already owns {vehicle.Name}.`, 3, `warning`)
		return false
	end
end

local function removeVehicle(player, target, vehicle)
	local data = getPlayerVehicleData(target)

	if data[vehicle.Name] then
		data[vehicle.Name] = nil
		vehicleData:SetAsync(player.UserId, data)
		updatePlateData(player)

		notificationEvent(player, `client`, `Action successful`, `{vehicle.Name} has been removed from {target.Name}.`, 3, `success`)
		notificationEvent(target, `client`, `Vehicle removed`, `{player.Name} has removed {vehicle.Name}.`, 3, `warning`)
		
		local fieldsData = {
			{name = "Admin User", value = player.Name, inline = false},
			{name = "Action", value = "Remove Vehicle", inline = true},
			{name = "Target", value = target.Name, inline = true},
			{name = "Vehicle", value = vehicle.Name, inline = true},
		}
		
		if systemConfig.adminConsole.webhook.enabled then 
			postWebhook(systemConfig.adminConsole.webhook.url, fieldsData, "Vehicle Admin Console - Logger",  "Vehicle Admin Console Command Executed", "Vehicle Admin Console Log")
		end
		
		return true
	else
		notificationEvent(player, `client`, `Error`, `{target.Name} does not own {vehicle.Name}.`, 3, `warning`)
		return false
	end
end

local function wipeVehicles(player, target)
	local data = getPlayerVehicleData(target)
	
	for key in pairs(data) do
		data[key] = nil
	end

	vehicleData:SetAsync(target.UserId, data)
	playerVehicles[target] = data
	updatePlateData(player)
	
	notificationEvent(player, `client`, `Action successful`, `Vehicle data wiped for {target.Name}.`, 3, `success`)
	notificationEvent(target, `client`, `Vehicles wiped`, `{player.Name} has removed all your vehicles.`, 3, `warning`)
	
	local fieldsData = {
		{name = "Admin User", value = player.Name, inline = false},
		{name = "Action", value = "Wipe Vehicle Data", inline = true},
		{name = "Target", value = target.Name, inline = true},
	}

	if systemConfig.adminConsole.webhook.enabled then 
		postWebhook(systemConfig.adminConsole.webhook.url, fieldsData, "Vehicle Admin Console - Logger",  "Vehicle Admin Console Command Executed", "Vehicle Admin Console Log")
	end
	
	return true
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework, system)
	find = _framework.find
	postWebhook = _framework.postWebhook
	notificationEvent = _framework.notificationEvent
	getSystemCompatibility = _framework.getSystemCompatibility
	
	framework = _framework
	teams = framework.useService("Teams")
	players = framework.useService("Players")
	dataStoreService = framework.useService("DataStoreService")
	marketplaceService = framework.useService("MarketplaceService")
	proximityPromptService = framework.useService("ProximityPromptService")
	mdtSystem = getSystemCompatibility("Advanced MDT/CAD System")
	
	guis = system.Guis
	assets = system.Assets
	config = require(system.Config)
	systemConfig = config.systemConfig
	economyConfig = config.economyConfig
	dataConfig = config.dataConfig
	
	spawners = find(workspace, "Vehicle Spawner/spawners")
	vehicleData = dataStoreService:GetDataStore(dataConfig.datastoreVehicleKey)
	
	spawnerPromptName = "vehiclePrompt"
	spawnerUIName = "vehicleSpawnerUI"
	
	if not find(workspace, "vehicles") then
		local vehiclesF = Instance.new("Folder")
		vehiclesF.Name = "vehicles"
		vehiclesF.Parent = workspace
	end
	activeVehicles = find(workspace, "vehicles")
	
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") and descendant.Name == spawnerPromptName then
			descendant.ObjectText = descendant.Parent.Name
		end
	end

	for _, vehicle in pairs(assets:GetDescendants()) do
		if vehicle:IsA("Model") and find(vehicle, "vehConfig") then
			local driveSeat = nil
			for _, part in ipairs(vehicle:GetDescendants()) do
				if part:IsA("VehicleSeat") and (part.Name == "DriveSeat" or part.Name == "VehicleSeat" or part.Name == "DriverSeat") then
					driveSeat = part
					break
				end
			end
			if driveSeat then
				vehicle.PrimaryPart = driveSeat
			else
				warn(`URBAN STUDIOS - Vehicle Spawner Warning: No drive seat found in '{vehicle.Name}'.`)
				warn(`URBAN STUDIOS - Vehicle Spawner Alert: A-Chassis vehicles only.`)
				vehicle:Destroy()
			end
		end
	end
	
	for _, teamVehicles in pairs(assets:GetChildren()) do
		if teamVehicles:IsA("Folder") then
			table.insert(vehiclesStorage, {vehicles = find(assets, `{teamVehicles.Name}/vehicles`), spawner = find(spawners, `{teamVehicles.Name}`)})
		end
	end
	
	for _, plot in pairs(spawners:GetDescendants()) do
		if plot:IsA("BasePart") then
			plot.Transparency = 1
			plot.CanCollide = false
			plot.Anchored = true
		end
	end
	
	proximityPromptService.PromptTriggered:Connect(function(prompt, player)
		promptTriggered(prompt, player)
	end)
	
	players.PlayerAdded:Connect(function(player)
		onPlayerAdded(player)
	end)
	
	players.PlayerRemoving:Connect(function(player)
		onPlayerRemoving(player)
	end)
end

function main.initiate(framework, system)
	local serverFunction = find(system.Functions, "vehicleServer")
	
	serverFunction.OnServerInvoke = function(...)
		local inputs = {...}
		local player = inputs[1]
		local action = inputs[2]
		
		if action == "ownCheck" then
			return playerVehicles[player]
		elseif action == "purchase" then
			local vehicle = inputs[3]
			return(vehiclePurchase(player, vehicle))
		elseif action == "spawn" then
			local vehicle = inputs[3]
			local color = inputs[4]
			return(vehicleSpawn(player, vehicle, color))
			
			-- | VEHICLE ADMIN ACTIONS | --
		elseif action == "targetCheck" then
			local target = inputs[3]
			return playerVehicles[target]
		elseif action == "add" then
			local target = inputs[3]
			local vehicle = inputs[4]
			return(addVehicle(player, target, vehicle))
		elseif action == "remove" then
			local target = inputs[3]
			local vehicle = inputs[4]
			return(removeVehicle(player, target, vehicle))
		elseif action == "wipe" then
			local target = inputs[3]
			return(wipeVehicles(player, target))
		end
	end
end

return main