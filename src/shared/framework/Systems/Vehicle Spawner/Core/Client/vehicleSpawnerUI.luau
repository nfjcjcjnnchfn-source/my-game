local main = {}

local framework
local config
local systemConfig
local economyConfig
local serverFunction
local backgroundFX

local players
local tweenService
local userInputService
local marketplaceService
local player
local character

local UI
local interface
local background
local interactions
local mainFrame
local top

local filters
local vehicles
local vehiclesDisplay
local process

local filterBrand
local filterBrandDisplay
local filterPass
local filterPassDisplay
local filterSort
local filterSortDisplay
local filterTypes
local filterTypesDisplay

local dealershipConfig
local dealerVehicles
local _dealerConfig
local dealerConfig
local dealer

local selectedColor
local lastSelectedColorButton
local selectedSortButton
local selectedBrandButton
local selectedCategoryButton

local uniqueBrands = {}
local uniquePasses = {}
local uniqueCategories = {}
local allVehicleTemplates = {}

local rotationY = 0
local verticalAngle = -10
local isDragging = false
local lastPos

local action = nil
local selectedVehicle = nil

local filtersTable = {
	pass = {},
	brands = {},
	categories = {},
	sort = nil,
}

local connections = {}

local debounce = false
local _debounce = false

-- || UI FUNCTIONS || --

local function uiPosition(action, mainFrame)
	local positions = {
		close = UDim2.new(0.5, 0, -0.5, 0),
		open = UDim2.new(0.5, 0, 0.5, 0)
	}
	local targetPosition = positions[action]
	if targetPosition then
		mainFrame:TweenPosition(targetPosition, Enum.EasingDirection.Out, Enum.EasingStyle.Sine, 0.6, false)
	end
end

local function reset()
	if dealershipConfig.colorChange.enabled and lastSelectedColorButton then
		selectedColor = nil
		lastSelectedColorButton.UIStroke.Enabled = false
	end
end

local function back()
	if _debounce then return end
	_debounce = true
	reset()
	vehicles.Visible = true
	process.Visible = false
	task.wait(1)
	_debounce = false
end

local function closeUI()
	if _debounce then return end
	_debounce = true
	reset()
	backgroundFX.setBackgroundFX(framework, false)
	character.HumanoidRootPart.Anchored = false
	uiPosition("close", UI.Interface.background)
	framework.removeUI(player, "client", UI.Name)
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	task.wait(1)
	_debounce = false
end

-- | FILTERS | --

local function filtersTab()
	if vehicles.Visible == true then
		vehicles.Visible = false
		filters.Visible = true
	else
		filters.Visible = false
		vehicles.Visible = true
	end
end

local function hasSelected(selectionDict)
	return next(selectionDict) ~= nil
end

local function allFiltersCleared()
	return not hasSelected(filtersTable.brands)
		and not hasSelected(filtersTable.categories)
		and not filtersTable.sort
		and not filtersTable.pass
end

local function applyFilters()
	local bank = 0
	do
		local economyData = framework.getPlayerEconomy(player)
		if economyData then
			bank = economyData.bank.Value
		end
	end

	local passSelected = next(filtersTable.pass) ~= nil
	local brandSelected    = hasSelected(filtersTable.brands)
	local categorySelected = hasSelected(filtersTable.categories)
	
	for _, template in ipairs(allVehicleTemplates) do
		local brandAttr    = (template:GetAttribute("brand")    or "")
		local categoryAttr = (template:GetAttribute("category") or "")
		local priceAttr    = (template:GetAttribute("price")    or 0)
		local passAttr = template:GetAttribute("pass")

		local visible = true

		if brandSelected and not filtersTable.brands[brandAttr] then
			visible = false
		end
		if categorySelected and not filtersTable.categories[categoryAttr] then
			visible = false
		end
		if filtersTable.sort == "affordable" and priceAttr > bank then
			visible = false
		end
		if passSelected then
			if not passAttr or not filtersTable.pass[passAttr] then
				visible = false
			end
		end


		template.Visible = visible
	end
	
	if filtersTable.sort == "highToLow"
		or filtersTable.sort == "lowToHigh"
		or filtersTable.sort == "brand"
	then
		table.sort(allVehicleTemplates, function(a, b)
			local priceA = (a:GetAttribute("price")  or 0)
			local priceB = (b:GetAttribute("price")  or 0)
			local brandA = (a:GetAttribute("brand")  or ""):lower()
			local brandB = (b:GetAttribute("brand")  or ""):lower()

			if filtersTable.sort == "highToLow" then
				return priceA > priceB
			elseif filtersTable.sort == "lowToHigh" then
				return priceA < priceB
			elseif filtersTable.sort == "brand" then
				return brandA < brandB
			end
		end)

		for i, template in ipairs(allVehicleTemplates) do
			template.LayoutOrder = i
		end
	elseif allFiltersCleared() then
		table.sort(allVehicleTemplates, function(a, b)
			local indexA = a:GetAttribute("originalIndex") or 0
			local indexB = b:GetAttribute("originalIndex") or 0
			return indexA < indexB
		end)

		for i, template in ipairs(allVehicleTemplates) do
			template.LayoutOrder = i
			template.Visible = true
		end
	end
end

local function clearFilters()
	for key in pairs(filtersTable.brands) do
		filtersTable.brands[key] = nil
	end
	for key in pairs(filtersTable.categories) do
		filtersTable.categories[key] = nil
	end
	for key in pairs(filtersTable.pass) do
		filtersTable.pass[key] = nil
	end
	filtersTable.sort = nil

	for _, button in ipairs(filterBrandDisplay:GetChildren()) do
		if button:IsA("TextButton") then
			button.TextColor3 = Color3.fromRGB(198, 198, 198)
		end
	end
	for _, button in ipairs(filterTypesDisplay:GetChildren()) do
		if button:IsA("TextButton") then
			button.TextColor3 = Color3.fromRGB(198, 198, 198)
		end
	end
	for _, button in ipairs(filterSortDisplay:GetChildren()) do
		if button:IsA("TextButton") then
			button.TextColor3 = Color3.fromRGB(198, 198, 198)
		end
	end
	for _, button in ipairs(filterPassDisplay:GetChildren()) do
		if button:IsA("TextButton") then
			button.TextColor3 = Color3.fromRGB(198, 198, 198)
		end
	end

	applyFilters()
end

local function generateBrandFrames(uniqueBrands)
	local brandList = {}
	for brand in pairs(uniqueBrands) do
		table.insert(brandList, brand)
	end
	table.sort(brandList)

	for _, brand in ipairs(brandList) do
		local template = filterBrandDisplay.template.vehicleBrand:Clone()
		template.Name = brand
		template.Text = brand
		template.Visible = true
		template.Parent = filterBrandDisplay

		template.Activated:Connect(function()
			if filtersTable.brands[brand] then
				filtersTable.brands[brand] = nil
				template.TextColor3 = Color3.fromRGB(198, 198, 198)
			else
				filtersTable.brands[brand] = true
				template.TextColor3 = Color3.fromRGB(255, 215, 0)
			end
			applyFilters()
		end)
	end

	filterBrandDisplay.CanvasSize = UDim2.new(0, 0, 0, filterBrandDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
end

local function generatePassFrames(uniquePass)
	local passList = {}
	for passId in pairs(uniquePass) do
		table.insert(passList, passId)
	end
	table.sort(passList)

	for _, passId in ipairs(passList) do
		local template = filterPassDisplay.template.passName:Clone()
		template.Name = tostring(passId)

		local passName = "Pass ID: " .. passId
		local success, info = pcall(function()
			return marketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)
		end)
		if success and info and info.Name then
			passName = info.Name
		end

		template.Text = passName
		template.Visible = true
		template.Parent = filterPassDisplay

		template.Activated:Connect(function()
			if filtersTable.pass[passId] then
				filtersTable.pass[passId] = nil
				template.TextColor3 = Color3.fromRGB(198, 198, 198)
			else
				filtersTable.pass[passId] = true
				template.TextColor3 = Color3.fromRGB(255, 215, 0)
			end
			applyFilters()
		end)
	end

	filterPassDisplay.CanvasSize = UDim2.new(0, 0, 0, filterPassDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
end

local function generateCategoryFrames(uniqueCategories)
	local categoryList = {}
	for category in pairs(uniqueCategories) do
		table.insert(categoryList, category)
	end
	table.sort(categoryList)

	for _, category in ipairs(categoryList) do
		local template = filterTypesDisplay.template.vehicleType:Clone()
		template.Name = category
		template.Text = category
		template.Visible = true
		template.Parent = filterTypesDisplay

		template.Activated:Connect(function()
			if filtersTable.categories[category] then
				filtersTable.categories[category] = nil
				template.TextColor3 = Color3.fromRGB(198, 198, 198)
			else
				filtersTable.categories[category] = true
				template.TextColor3 = Color3.fromRGB(255, 215, 0)
			end
			applyFilters()
		end)
	end

	filterTypesDisplay.CanvasSize = UDim2.new(0, 0, 0, filterTypesDisplay.UIListLayout.AbsoluteContentSize.Y + 15)
end

-- | VEHICLE VIEWPORT | --

local function resetAngles()
	rotationY = 0
end

local function removeScripts(model: Model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		end
	end
end

local function centerModelHorizontally(model: Model)
	local cframe, size = model:GetBoundingBox()
	local pos = cframe.Position
	local offset = CFrame.new(-pos.X, 0, -pos.Z)

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CFrame = offset * descendant.CFrame
		end
	end
end

local function centerModelAtOrigin(model: Model)
	local cframe, size = model:GetBoundingBox()
	local offsetCF = CFrame.new(-cframe.Position)

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CFrame = offsetCF:ToWorldSpace(descendant.CFrame)
		end
	end
end

local function rotateVehicle(vehicleClone: Model, rotationYValue: number)
	local ry = math.rad(rotationYValue)
	local vx = math.rad(verticalAngle)
	local rotationCF = CFrame.Angles(vx, ry, 0)
	vehicleClone:PivotTo(rotationCF)
end

local function onInputChanged(input, vehicleClone: Model)
	if not isDragging then return end

	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
	then
		local newPos = Vector2.new(input.Position.X, input.Position.Y)
		local delta  = newPos - lastPos
		lastPos = newPos
		rotationY -= delta.X * 0.3

		rotateVehicle(vehicleClone, rotationY)
	end
end

local function startDrag(input)
	isDragging = true
	lastPos = Vector2.new(input.Position.X, input.Position.Y)
end

local function stopDrag()
	isDragging = false
end

local function setupCamera(viewport: ViewportFrame)
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.new(0, 1, -3) 
		* CFrame.lookAt(Vector3.new(1, 1, -10), Vector3.new(0, 0, 0))


	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return camera
end

local function resetViewport(viewport: ViewportFrame)
	for _, child in ipairs(viewport.WorldModel:GetChildren()) do
		child:Destroy()
	end
end

local function updateViewport(viewport: ViewportFrame, vehicle: Model)
	resetViewport(viewport)

	local oldCam = viewport:FindFirstChildOfClass("Camera")
	if oldCam then
		oldCam:Destroy()
	end

	local camera = setupCamera(viewport)
	local vehicleClone = vehicle:Clone()
	
	removeScripts(vehicleClone)
	centerModelAtOrigin(vehicleClone)
	centerModelHorizontally(vehicleClone)
	vehicleClone.Parent = viewport.WorldModel
	
	resetAngles()
	rotateVehicle(vehicleClone, rotationY)

	viewport.MouseEnter:Connect(function()
		userInputService.MouseBehavior = Enum.MouseBehavior.Default
	end)

	viewport.MouseLeave:Connect(function()
		stopDrag()
	end)

	viewport.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 
			or input.UserInputType == Enum.UserInputType.Touch then
			startDrag(input)
		end
	end)

	viewport.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 
			or input.UserInputType == Enum.UserInputType.Touch then
			stopDrag()
		end
	end)

	viewport.InputChanged:Connect(function(input)
		onInputChanged(input, vehicleClone)
	end)
end

-- | VEHICLE ACTIONS | --

local function ownCheck(vehicle)
	return serverFunction:InvokeServer("ownCheck")[vehicle.Name]
end

local function manageAction(vehicle, vehConfig, vehStats, owned)
	selectedVehicle = vehicle
	process.info.name.Text = vehicle.Name
	process.info.category.Text = vehConfig.category
	updateViewport(process.viewport, vehicle)

	local function calculateSize(statValue)
		local maxScale = 1
		local normalizedValue = math.clamp(statValue / 10, 0, 1)
		return UDim2.new(normalizedValue * maxScale, 0, 1, 0)
	end

	process.info.stats.acceleration.value.Size = calculateSize(vehStats.acceleration)
	process.info.stats.speed.value.Size = calculateSize(vehStats.speed)

	if not owned then
		process.info.price.Text = `{config.economyConfig.currencySymbol}{framework.addComma(vehConfig.price)}`
		process.info.action.title.Text = "PURCHASE"
		
		process.info.colorDisplay.Visible = false
		action = "purchase"
	else
		process.info.price.Text = ""
		process.info.action.title.Text = "SPAWN"
		process.info.colorDisplay.Visible = true
		action = "spawn"
	end

	vehicles.Visible = false
	process.Visible = true
end

local function processAction()
	if debounce then return end
	debounce = true
	
	local response = serverFunction:InvokeServer(
		action,
		selectedVehicle,
		(action == "spawn") and selectedColor or nil
	)
	
	if response then
		if response.status == "spawned" then
			closeUI()
		elseif response.status == "purchased" then
			local vehicle = response.vehicle
			local vehConfig = response.vehConfig
			local vehStats = response.vehStats
			local owned = response.owned

			manageAction(vehicle, vehConfig, vehStats, owned)
			loadVehicles()
		end
	end
	
	task.wait(1)
	debounce = false
end

local function loadColors()
	if dealershipConfig.colorChange.enabled then
		for index, color in ipairs(dealershipConfig.colorChange.colors) do
			local template = process.info.colorDisplay.color.template.color:Clone()
			local gradient = template.UIGradient

			template.Name = `color{index}`
			template.BackgroundColor3 = color
			template.Visible = true
			template.Parent = process.info.colorDisplay.color

			local function darkenColor(origColor, amount)
				local r = origColor.r * amount
				local g = origColor.g * amount
				local b = origColor.b * amount
				return Color3.new(r, g, b)
			end

			local darkerColor = darkenColor(color, 0.7)
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(1, darkerColor)
			})

			if template.UIStroke then
				template.UIStroke.Enabled = false
			end

			template.Activated:Connect(function()
				if lastSelectedColorButton and lastSelectedColorButton.UIStroke then
					lastSelectedColorButton.UIStroke.Enabled = false
				end
				if template.UIStroke then
					template.UIStroke.Enabled = true
				end
				
				local r = math.floor(template.BackgroundColor3.R * 255)
				local g = math.floor(template.BackgroundColor3.G * 255)
				local b = math.floor(template.BackgroundColor3.B * 255)
				selectedColor = string.format("%d,%d,%d", r, g, b)

				lastSelectedColorButton = template
			end)
		end

		process.info.colorDisplay.CanvasSize = UDim2.new(
			0, process.info.colorDisplay.color.UIListLayout.AbsoluteContentSize.X + 15,
			0, 0
		)
	end
end

function loadVehicles()
	uniqueCategories = {}
	uniqueBrands = {}
	uniquePasses = {}
	local index = 0
	
	for _, vehicleTemplate in pairs(vehiclesDisplay:GetChildren()) do
		if vehicleTemplate:IsA("TextButton") then
			vehicleTemplate:Destroy()
		end
	end
	
	for _, vehicle in pairs(dealerVehicles:GetChildren()) do
		if vehicle:IsA("Model") and framework.find(vehicle, "vehConfig") then
			index += 1
			local vehConfig = require(framework.find(vehicle, "vehConfig")).vehicleConfig
			local vehStats = require(framework.find(vehicle, "vehConfig")).vehicleStats
			local template = vehiclesDisplay.template.vehicleName:Clone()
			local owned

			template.Name = vehicle.Name
			template.name.Text = vehicle.Name
			template.category.Text = vehConfig.category
			
			if ownCheck(vehicle) then
				owned = true
				template.price.Text = "SPAWN"
				template.price.TextColor3 = Color3.fromRGB(198, 198, 198)
			else
				owned = false
				template.price.Text = `{config.economyConfig.currencySymbol}{framework.addComma(vehConfig.price)}`
				template.price.TextColor3 = Color3.fromRGB(112, 198, 123)
			end

			template.Activated:Connect(function()
				manageAction(vehicle, vehConfig, vehStats, owned)
			end)

			template:SetAttribute("originalIndex", index)
			template:SetAttribute("price", vehConfig.price)
			template:SetAttribute("brand", vehConfig.brand)
			template:SetAttribute("category", vehConfig.category)

			template.Visible = true
			template.Parent = vehiclesDisplay

			table.insert(allVehicleTemplates, template)

			if not uniqueBrands[vehConfig.brand] then
				uniqueBrands[vehConfig.brand] = true
			end

			if not uniqueCategories[vehConfig.category] then
				uniqueCategories[vehConfig.category] = true
			end
			
			if vehConfig.gamepass.enabled then
				template:SetAttribute("pass", vehConfig.gamepass.id)
				if not uniquePasses[vehConfig.gamepass.id] then
					uniquePasses[vehConfig.gamepass.id] = true
				end
			end
		else
			warn("URBAN STUDIOS - Vehicle Spawner Warning: vehicle must be a Model with 'vehConfig' inside.")
		end
	end

	generatePassFrames(uniquePasses)
	generateBrandFrames(uniqueBrands)
	generateCategoryFrames(uniqueCategories)
	
	vehicles.CanvasSize = UDim2.new(0, 0, 0, vehiclesDisplay.UIGridLayout.AbsoluteContentSize.Y + 15)
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework, system)
	framework = _framework
	config = require(system.Config)
	systemConfig = config.systemConfig
	economyConfig = config.economyConfig
	backgroundFX = framework.getLibrary("backgroundFX")
	serverFunction = framework.find(system.Functions, "vehicleServer")

	players = framework.useService("Players")
	tweenService = framework.useService("TweenService")
	userInputService = framework.useService("UserInputService")
	marketplaceService = framework.useService("MarketplaceService")
	player = players.LocalPlayer
	character = player.Character or player.CharacterAdded:Wait()
	dealershipConfig = require(framework.find(system.Assets, `{player.Team.Name}/dealershipConfig`)).dealershipConfig
	
	UI = framework.find(player.PlayerGui, script.Name, true)
	if not UI then return end

	interface = UI.Interface
	background = interface.background
	interactions = background.interactions
	mainFrame = background.main
	top = background.top
	
	filters = mainFrame.filters
	filterBrand = filters.brand
	filterBrandDisplay = filterBrand.brandDisplay
	filterPass = filters.pass
	filterPassDisplay = filterPass.passDisplay
	filterSort = filters.sort
	filterSortDisplay = filterSort.sortDisplay
	filterTypes = filters.types
	filterTypesDisplay = filterTypes.typesDisplay
	
	vehicles = mainFrame.vehicles
	vehiclesDisplay = vehicles.vehiclesDisplay
	process = mainFrame.process
	
	dealer = UI:GetAttribute("dealer")
	dealerVehicles = framework.find(system.Assets, `{dealer}/vehicles`)
	_dealerConfig = require(framework.find(system.Assets, `{dealer}/dealershipConfig`))
	dealerConfig = _dealerConfig.dealershipConfig
	
	background.Position = UDim2.new(0.5, 0, -0.5, 0)
	character.HumanoidRootPart.Anchored = true
	top.title.Text = dealerConfig.name
	
	local economyData = framework.getPlayerEconomy(player)
	if economyData then
		local wallet = economyData.wallet
		local bank = economyData.bank

		interactions.money.bank.Text = `{config.economyConfig.currencySymbol}{framework.addComma(bank.Value)}`
		
		table.insert(connections, bank:GetPropertyChangedSignal("Value"):Connect(function()
			interactions.money.bank.Text = `{config.economyConfig.currencySymbol}{framework.addComma(bank.Value)}`
		end))
	end
	
	loadVehicles()
	loadColors()

	for _, sortButton in ipairs(filterSortDisplay:GetChildren()) do
		if sortButton:IsA("TextButton") then
			sortButton.Activated:Connect(function()
				if filtersTable.sort == sortButton.Name then
					filtersTable.sort = nil
					sortButton.TextColor3 = Color3.fromRGB(198, 198, 198)
					selectedSortButton = nil
				else
					if selectedSortButton then
						selectedSortButton.TextColor3 = Color3.fromRGB(198, 198, 198)
					end
					
					filtersTable.sort = sortButton.Name
					sortButton.TextColor3 = Color3.fromRGB(255, 215, 0)
					selectedSortButton = sortButton
				end
				applyFilters()
			end)
		end
	end
	
	backgroundFX.setBackgroundFX(framework, true, -1, 12)
	uiPosition("open", background)
	
	process.info.action.Activated:Connect(processAction)
	interactions.filters.Activated:Connect(filtersTab)
	interactions.clear.Activated:Connect(clearFilters)
	process.info.back.Activated:Connect(back)
	top.exit.Activated:Connect(closeUI)
end

function main.initiate()
end

return main