local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Icon = require(ReplicatedStorage:WaitForChild("Icon"))

local player = Players.LocalPlayer
local gui = script.Parent
local main = gui:WaitForChild("Main")
local optionsList = main:WaitForChild("Options")
local pages = main:WaitForChild("Pages")

local uiToggle = gui:WaitForChild("UIToggle")
uiToggle.Visible = false

local closeBtn = main:WaitForChild("Close")
local createPresetBtn = main:WaitForChild("CreateCommunityPreset")
local presetNameBox = main:WaitForChild("CommunityPresetName")

local remotes = ReplicatedStorage:WaitForChild("TuningRemotes")
local saveRemote = remotes:WaitForChild("SaveTune")
local loadRemote = remotes:WaitForChild("LoadTune")
local getFeedRemote = remotes:WaitForChild("GetRecentFeed")
local incrementRemote = remotes:WaitForChild("IncrementDownload")

local savePersonalRemote = remotes:WaitForChild("SavePersonal")
local loadPersonalRemote = remotes:WaitForChild("LoadPersonal")

local currentBike = nil
local activeTune = nil
local activeStuntTune = nil
local isFetchingFeed = false
local isSaving = false
local factoryTune = {}
local factoryStuntTune = {}

local InfinitePresetsPass = 12345678
local Premium_Categories = {
	--Wheelie = 12345678,
	--Weight = 12345678,
	--Brakes = 12345678,
	Gearing = 1235456789,
}

local ownedPasses = {}

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled
if isMobile and optionsList:FindFirstChild("Controls") then optionsList.Controls.Visible = false end

local tuningIcon = Icon.new()
	:setName("Tune Bike")
	:setImage("rbxassetid://91799697312037")
	:bindToggleItem(main)
	:setEnabled(false)

tuningIcon.selected:Connect(function()
	optionsList.Visible = true
	closeBtn.Text = "X"
	for _, page in pairs(pages:GetChildren()) do if page:IsA("Frame") then page.Visible = false end end
end)

local function FormatNumber(n)
	n = tonumber(n) or 0
	if n >= 1000000 then return string.format("%.1fM", n / 1000000):gsub("%.0M", "M")
	elseif n >= 1000 then return string.format("%.1fK", n / 1000):gsub("%.0K", "K")
	else return tostring(n) end
end

local function CheckGamepasses()
	for category, passId in pairs(Premium_Categories) do
		pcall(function() ownedPasses[category] = MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId) end)
		local btn = optionsList:FindFirstChild(category)
		if btn and btn:FindFirstChild("LockIcon") then btn.LockIcon.Visible = not ownedPasses[category] end
	end
end

task.spawn(CheckGamepasses)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, wasPurchased)
	if plr == player and wasPurchased then CheckGamepasses() end
end)

local draggingSlider = false
local currentSlider = nil
local activeSliders = {} 

local draggingMain = false
local dragStartPos = nil
local frameStartPos = nil

main.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingMain = true
		dragStartPos = input.Position
		frameStartPos = main.Position
	end
end)

main.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingMain = false
	end
end)

local function DeepCopy(original)
	local copy = {}
	for k, v in pairs(original) do
		if type(v) == "table" then copy[k] = DeepCopy(v) else copy[k] = v end
	end
	return copy
end

local function GetActiveTunePackage()
	local package = {
		MainTune = {
			CGHeight = activeTune.CGHeight, WeightDistribution = activeTune.WeightDistribution,
			FSusLength = activeTune.FSusLength, FSusStiffness = activeTune.FSusStiffness, FSusDamping = activeTune.FSusDamping, FCompLimit = activeTune.FCompLimit, FExtLimit = activeTune.FExtLimit,
			RSusLength = activeTune.RSusLength, RSusStiffness = activeTune.RSusStiffness, RSusDamping = activeTune.RSusDamping, RCompLimit = activeTune.RCompLimit, RExtLimit = activeTune.RExtLimit,
			MaxLean = activeTune.MaxLean, LeanSpeed = activeTune.LeanSpeed, LeanD = activeTune.LeanD, LeanP = activeTune.LeanP, SteerAngle = activeTune.SteerAngle,
			Ratios = activeTune.Ratios, Horsepower = activeTune.Horsepower, CurveMult = activeTune.CurveMult, PeakSharpness = activeTune.PeakSharpness,
			FBrakeForce = activeTune.FBrakeForce, RBrakeForce = activeTune.RBrakeForce, BrakesRatio = activeTune.BrakesRatio,
			TirePreset = activeTune.TirePreset, HeatWearPreset = activeTune.HeatWearPreset, GripMultiplier = activeTune.GripMultiplier
		},
		Peripherals = activeTune.Peripherals
	}
	if activeStuntTune and activeStuntTune.Wheelie then package.StuntTune = { Wheelie = activeStuntTune.Wheelie } end

	local serializedControls = {}
	for k, v in pairs(activeTune.Controls) do serializedControls[k] = v.Name end

	return package, serializedControls
end

local autoSavePending = false
local function QueueAutoSave()
	if autoSavePending or not currentBike then return end
	autoSavePending = true
	task.delay(1.0, function()
		autoSavePending = false
		if currentBike and activeTune then
			local tData, cData = GetActiveTunePackage()
			savePersonalRemote:FireServer(currentBike.Name, tData, cData)
		end
	end)
end

local function CreateSlider(sliderFrame, minValue, maxValue, defaultValue, targetTable, tuneKey, uniqueId, callback)
	local bar = sliderFrame
	local barBg = bar.Parent
	local mainNode = barBg.Parent

	barBg.Selectable = true
	barBg.Active = true

	local valueLabel = barBg:FindFirstChild("Value") or mainNode:FindFirstChild("Value")
	local hasPercent = false

	if valueLabel and valueLabel:IsA("TextLabel") then
		if valueLabel.Text:match("%%") then hasPercent = true end
	end

	local range = maxValue - minValue
	local percentage = math.clamp((defaultValue - minValue) / range, 0, 1)

	bar.Position = UDim2.new(percentage, 0, bar.Position.Y.Scale, bar.Position.Y.Offset)

	local function UpdateText(val)
		if valueLabel then
			local formatted = string.format("%.2f", val):gsub("%.?0+$", "")
			if formatted == "" or formatted == "-" then formatted = "0" end
			if hasPercent then formatted = formatted .. "%" end
			valueLabel.Text = formatted
		end
	end

	UpdateText(defaultValue)

	activeSliders[uniqueId] = {
		bar = bar, min = minValue, max = maxValue, tableRef = targetTable, key = tuneKey,
		UpdateVisual = function(newVal)
			local p = math.clamp((newVal - minValue) / range, 0, 1)
			bar.Position = UDim2.new(p, 0, bar.Position.Y.Scale, bar.Position.Y.Offset)
			UpdateText(newVal)
		end,
		UpdateText = UpdateText
	}

	barBg.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
			draggingSlider = true
			currentSlider = activeSliders[uniqueId]
			currentSlider.callback = callback

			if input.KeyCode ~= Enum.KeyCode.ButtonA then
				local mousePos = input.Position.X
				local bgPos = barBg.AbsolutePosition.X
				local bgSize = barBg.AbsoluteSize.X
				local p = math.clamp((mousePos - bgPos) / bgSize, 0, 1)

				bar.Position = UDim2.new(p, 0, bar.Position.Y.Scale, bar.Position.Y.Offset)
				local newValue = minValue + (range * p)

				UpdateText(newValue)
				if currentSlider.tableRef then currentSlider.tableRef[tuneKey] = newValue end
				if callback then callback(newValue) end
			end
		end
	end)
end

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then
		if draggingSlider then
			draggingSlider = false
			currentSlider = nil
			QueueAutoSave()
		end
		if input.KeyCode ~= Enum.KeyCode.ButtonA then
			draggingMain = false
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if draggingSlider and currentSlider then
			local barBg = currentSlider.bar.Parent
			local mousePos = input.Position.X
			local bgPos = barBg.AbsolutePosition.X
			local bgSize = barBg.AbsoluteSize.X

			local percentage = math.clamp((mousePos - bgPos) / bgSize, 0, 1)
			currentSlider.bar.Position = UDim2.new(percentage, 0, currentSlider.bar.Position.Y.Scale, currentSlider.bar.Position.Y.Offset)

			local newValue = currentSlider.min + ((currentSlider.max - currentSlider.min) * percentage)

			if currentSlider.UpdateText then currentSlider.UpdateText(newValue) end
			if currentSlider.tableRef then currentSlider.tableRef[currentSlider.key] = newValue end
			if currentSlider.callback then currentSlider.callback(newValue) end

		elseif draggingMain and dragStartPos and frameStartPos and not draggingSlider then
			local delta = input.Position - dragStartPos
			main.Position = UDim2.new(frameStartPos.X.Scale, frameStartPos.X.Offset + delta.X, frameStartPos.Y.Scale, frameStartPos.Y.Offset + delta.Y)
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if draggingSlider and currentSlider then
		for _, gamepad in ipairs(UserInputService:GetConnectedGamepads()) do
			for _, input in ipairs(UserInputService:GetGamepadState(gamepad)) do
				if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.1 then

					local moveSpeed = 0.8 * dt 
					local range = currentSlider.max - currentSlider.min
					local currentVal = currentSlider.tableRef[currentSlider.key]

					local p = math.clamp(((currentVal - currentSlider.min) / range) + (input.Position.X * moveSpeed), 0, 1)

					currentSlider.bar.Position = UDim2.new(p, 0, currentSlider.bar.Position.Y.Scale, currentSlider.bar.Position.Y.Offset)
					local newValue = currentSlider.min + (range * p)

					if currentSlider.UpdateText then currentSlider.UpdateText(newValue) end
					if currentSlider.tableRef then currentSlider.tableRef[currentSlider.key] = newValue end
					if currentSlider.callback then currentSlider.callback(newValue) end

					return
				end
			end
		end
	end
end)

local function UpdateAllVisualSliders()
	for _, sliderData in pairs(activeSliders) do
		if sliderData.tableRef and sliderData.tableRef[sliderData.key] then
			sliderData.UpdateVisual(sliderData.tableRef[sliderData.key])
		end
	end
end

local function RefreshBikePhysics()
	if not currentBike or not activeTune then return end

	local fWheel = currentBike.FrontSection.Wheel
	local rWheel = currentBike.RearSection.Wheel
	local center = rWheel.Position:Lerp(fWheel.Position, activeTune.WeightDistribution / 100)
	local driveSeat = currentBike.DriveSeat
	local weight = currentBike.Body.Weight

	local targetCF = (driveSeat.CFrame - driveSeat.Position + center) * CFrame.new(0, activeTune.CGHeight, 0)
	local weightWeld = nil

	for _, w in pairs(game:GetService("JointsService"):GetChildren()) do
		if w:IsA("Weld") and ((w.Part0 == driveSeat and w.Part1 == weight) or (w.Part0 == weight and w.Part1 == driveSeat)) then weightWeld = w break end
	end
	if not weightWeld then
		for _, w in pairs(driveSeat:GetChildren()) do if w:IsA("Weld") and (w.Part0 == weight or w.Part1 == weight) then weightWeld = w break end end
		for _, w in pairs(weight:GetChildren()) do if w:IsA("Weld") and (w.Part0 == driveSeat or w.Part1 == driveSeat) then weightWeld = w break end end
	end

	if weightWeld then
		if weightWeld.Part1 == weight then weightWeld.C0 = CFrame.new() weightWeld.C1 = targetCF:inverse() * driveSeat.CFrame
		else weightWeld.C0 = CFrame.new() weightWeld.C1 = driveSeat.CFrame:inverse() * targetCF end
	else weight.CFrame = targetCF end

	local fSpring = currentBike.FrontSection.FrontSuspensionBase:FindFirstChildWhichIsA("SpringConstraint")
	local fPris = currentBike.FrontSection.FrontSuspensionBase:FindFirstChildWhichIsA("PrismaticConstraint")
	if fSpring then
		fSpring.FreeLength = activeTune.FSusLength + activeTune.FPreComp
		fSpring.MaxLength = activeTune.FSusLength + activeTune.FExtLimit
		fSpring.MinLength = activeTune.FSusLength - activeTune.FCompLimit
		fSpring.Stiffness = activeTune.FSusStiffness
		fSpring.Damping = activeTune.FSusDamping
	end
	if fPris then
		fPris.UpperLimit = activeTune.FSusLength + activeTune.FExtLimit
		fPris.LowerLimit = activeTune.FSusLength - activeTune.FCompLimit
	end

	local rSpring = currentBike.Body.RearSuspensionBase:FindFirstChildWhichIsA("SpringConstraint")
	if rSpring then
		rSpring.FreeLength = activeTune.RSusLength + activeTune.RPreComp
		rSpring.MaxLength = activeTune.RSusLength + activeTune.RExtLimit
		rSpring.MinLength = activeTune.RSusLength - activeTune.RCompLimit
		rSpring.Stiffness = activeTune.RSusStiffness
		rSpring.Damping = activeTune.RSusDamping
	end

	local leanGyro = currentBike.Body.bal:FindFirstChild("LeanGyro")
	if leanGyro then
		leanGyro.D = activeTune.LeanD
		leanGyro.MaxTorque = Vector3.new(0, 0, activeTune.LeanMaxTorque)
		leanGyro.P = activeTune.LeanP
	end

	local steerGyro = currentBike.FrontSection.TripleTreeHinge:FindFirstChild("SteeringGyro")
	if steerGyro then steerGyro.D = activeTune.SteerD steerGyro.P = activeTune.SteerP end
end

local function InitializeSliders()
	if not activeTune then return end

	local weightPage = pages:FindFirstChild("Weight")
	if weightPage then
		CreateSlider(weightPage.CenterOfGravity.CGSlider, -2, 2, activeTune.CGHeight, activeTune, "CGHeight", "Main_CGHeight", RefreshBikePhysics)
		CreateSlider(weightPage.Distribution.DistributionSlider, 0, 100, activeTune.WeightDistribution, activeTune, "WeightDistribution", "Main_WeightDist", RefreshBikePhysics)
	end

	local susPage = pages:FindFirstChild("Suspension")
	if susPage then
		local fSus = susPage.SuspensionList.Front
		CreateSlider(fSus.FSusLength.FSusLengthSlider, 0.5, 3, activeTune.FSusLength, activeTune, "FSusLength", "Main_FSusLength", RefreshBikePhysics)
		CreateSlider(fSus.FStiffness.FStiffnessSlider, 100, 1500, activeTune.FSusStiffness, activeTune, "FSusStiffness", "Main_FStiff", RefreshBikePhysics)
		CreateSlider(fSus.FDampening.FSusDampeningSlider, 10, 200, activeTune.FSusDamping, activeTune, "FSusDamping", "Main_FDamp", RefreshBikePhysics)
		CreateSlider(fSus.FSusCompressionLimit.FSusCompressionLimitSlider, 0.1, 1, activeTune.FCompLimit, activeTune, "FCompLimit", "Main_FComp", RefreshBikePhysics)
		CreateSlider(fSus.FSusExtensionLimit.FSusExtensionLimitSlider, 0.1, 2, activeTune.FExtLimit, activeTune, "FExtLimit", "Main_FExt", RefreshBikePhysics)

		local rSus = susPage.SuspensionList.Rear
		CreateSlider(rSus.RSusLength.RSusLengthSlider, 0.5, 3, activeTune.RSusLength, activeTune, "RSusLength", "Main_RSusLength", RefreshBikePhysics)
		CreateSlider(rSus.RStiffness.RStiffnessSlider, 100, 1500, activeTune.RSusStiffness, activeTune, "RSusStiffness", "Main_RStiff", RefreshBikePhysics)
		CreateSlider(rSus.RDampening.RSusDampeningSlider, 10, 200, activeTune.RSusDamping, activeTune, "RSusDamping", "Main_RDamp", RefreshBikePhysics)
		CreateSlider(rSus.RSusCompressionLimit.RSusCompressionLimitSlider, 0.1, 1, activeTune.RCompLimit, activeTune, "RCompLimit", "Main_RComp", RefreshBikePhysics)
		CreateSlider(rSus.RSusExtensionLimit.RSusExtensionLimitSlider, 0.1, 2, activeTune.RExtLimit, activeTune, "RExtLimit", "Main_RExt", RefreshBikePhysics)
	end

	local steerPage = pages:FindFirstChild("Steering")
	if steerPage then
		local steerAdj = steerPage.SteeringAdjustments
		CreateSlider(steerAdj.MaxLeanAngle.MaxLeanSlider, 20, 180, activeTune.MaxLean, activeTune, "MaxLean", "Main_MaxLean", function() end)
		CreateSlider(steerAdj.LeanSpeed.LeanSpeedSlider, 0.01, 0.2, activeTune.LeanSpeed, activeTune, "LeanSpeed", "Main_LeanSpeed", function() end)
		CreateSlider(steerAdj.Dampening.DampeningSlider, 10, 300, activeTune.LeanD, activeTune, "LeanD", "Main_LeanD", RefreshBikePhysics)
		CreateSlider(steerAdj.Power.PowerSlider, 100, 1500, activeTune.LeanP, activeTune, "LeanP", "Main_LeanP", RefreshBikePhysics)
		CreateSlider(steerAdj.SteeringSpeed.SteeringSpeedSlider, 10, 90, activeTune.SteerAngle, activeTune, "SteerAngle", "Main_SteerSpeed", function() end)
	end

	local brakePage = pages:FindFirstChild("Brakes")
	if brakePage then
		local bMain = brakePage:WaitForChild("BrakeMain")
		CreateSlider(bMain.Front.BrakebarBackground.FrontBrakeSlider, 50, 1500, activeTune.FBrakeForce, activeTune, "FBrakeForce", "Main_FBrake", function() end)
		CreateSlider(bMain.Rear.BrakebarBackground.RearBrakeSlider, 50, 1500, activeTune.RBrakeForce, activeTune, "RBrakeForce", "Main_RBrake", function() end)
		CreateSlider(bMain.Ratio.BrakebarBackground.BrakeRatioSlider, 0, 100, activeTune.BrakesRatio, activeTune, "BrakesRatio", "Main_BrakeRatio", function() end)
	end
end

local gearPage = pages:WaitForChild("Gearing")
local gearList = gearPage.GearList
local gearTemplate = gearList:WaitForChild("Template")
gearTemplate.Visible = false

local function PopulateGears()
	for _, child in pairs(gearList:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Template" then child:Destroy() end
	end

	if not currentBike or not activeTune then return end

	local engineConfigs = {
		{Name = "Horsepower", Key = "Horsepower", Min = factoryTune.Horsepower - 10, Max = factoryTune.Horsepower + 10},
		{Name = "Curve Mult", Key = "CurveMult", Min = 0.1, Max = 1.5},
		{Name = "Peak Sharp", Key = "PeakSharpness", Min = 0.1, Max = 1.0}
	}

	for _, conf in ipairs(engineConfigs) do
		local newGear = gearTemplate:Clone()
		newGear.Name = "Engine_" .. conf.Key
		if newGear:FindFirstChild("GearNumber") then newGear.GearNumber.Text = conf.Name end
		newGear.Visible = true
		newGear.Parent = gearList

		local sliderBar = newGear.GearbarBackground:FindFirstChild("GearSlider")
		if sliderBar then CreateSlider(sliderBar, conf.Min, conf.Max, activeTune[conf.Key] or factoryTune[conf.Key], activeTune, conf.Key, "Engine_"..conf.Key, function() end) end
	end

	for i = 2, #activeTune.Ratios do
		local newGear = gearTemplate:Clone()
		newGear.Name = "Gear" .. (i - 1)
		if newGear:FindFirstChild("GearNumber") then newGear.GearNumber.Text = "Gear " .. tostring(i - 1) end
		newGear.Visible = true
		newGear.Parent = gearList

		local sliderBar = newGear.GearbarBackground:FindFirstChild("GearSlider")
		if sliderBar then CreateSlider(sliderBar, 0.5, 6.0, activeTune.Ratios[i], activeTune.Ratios, i, "Gear_"..i, function() end) end
	end
end

local wheeliePage = pages:FindFirstChild("Wheelie")
local wheelieList = wheeliePage and wheeliePage:FindFirstChild("WheelieList")
local wheelieTemplate = wheelieList and wheelieList:FindFirstChild("Template")
if wheelieTemplate then wheelieTemplate.Visible = false end

local function PopulateWheelieSettings()
	if not wheelieList then return end
	for _, child in pairs(wheelieList:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Template" then child:Destroy() end
	end

	if not currentBike or not activeStuntTune or not activeStuntTune.Wheelie then return end

	local wheelieConfigs = {
		{Name = "Max Angle", Key = "MaxAngle", Min = 50, Max = 120}, 
		{Name = "Lift Power", Key = "Power", Min = 10, Max = 500},
		{Name = "Dampening", Key = "Dampening", Min = 5, Max = 40}, 
		{Name = "Swerve Angle", Key = "SwerveAngle", Min = 0, Max = 45},
		{Name = "Swerve Grip", Key = "SwerveGrip", Min = 1, Max = 50}
	}

	for _, conf in ipairs(wheelieConfigs) do
		local newSetting = wheelieTemplate:Clone()
		newSetting.Name = conf.Key
		if newSetting:FindFirstChild("GearNumber") then newSetting.GearNumber.Text = conf.Name end
		newSetting.Visible = true
		newSetting.Parent = wheelieList

		local currentValue = activeStuntTune.Wheelie[conf.Key] or conf.Min
		local bg = newSetting:WaitForChild("WheelieBarBackground")

		local sliderBar = bg:FindFirstChild("WheelieSlider") or bg:FindFirstChild("Slider") or bg:FindFirstChildWhichIsA("TextButton")

		if sliderBar then 
			CreateSlider(sliderBar, conf.Min, conf.Max, currentValue, activeStuntTune.Wheelie, conf.Key, "Wheelie_"..conf.Key, function(val) end) 
		end
	end
end

local controlsPage = pages:FindFirstChild("Controls")
local controlsList = controlsPage and controlsPage:FindFirstChild("ControlsList")
local bindTemplate = controlsList and controlsList:FindFirstChild("BindTemplate")
local sliderTemplate = controlsList and controlsList:FindFirstChild("SliderTemplate")
if bindTemplate then bindTemplate.Visible = false end
if sliderTemplate then sliderTemplate.Visible = false end

local function PopulateControls()
	if isMobile or not controlsList then return end
	for _, child in pairs(controlsList:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "BindTemplate" and child.Name ~= "SliderTemplate" then child:Destroy() end
	end
	if not currentBike or not activeTune then return end

	local sliders = {
		{Name = "Mouse Steer Width", Key = "MSteerWidth", Min = 10, Max = 100}, 
		{Name = "Mouse Deadzone", Key = "MSteerDZone", Min = 0, Max = 50},
		{Name = "L-Stick Deadzone", Key = "ControlLDZone", Min = 0, Max = 50}, 
		{Name = "R-Stick Deadzone", Key = "ControlRDZone", Min = 0, Max = 50}
	}

	for _, s in ipairs(sliders) do
		local node = sliderTemplate:Clone()
		node.Name = s.Key
		if node:FindFirstChild("SettingName") then node.SettingName.Text = s.Name end
		node.Visible = true
		node.Parent = controlsList

		local bg = node:WaitForChild("ControlbarBackground")
		local sliderBar = bg:FindFirstChild("ContolSlider") or bg:FindFirstChild("ControlSlider")

		if sliderBar then
			CreateSlider(sliderBar, s.Min, s.Max, activeTune.Peripherals[s.Key], activeTune.Peripherals, s.Key, "Ctrl_"..s.Key, function(val)
				local int = player.PlayerGui:FindFirstChild("Interface")
				if int and int:FindFirstChild("Controls") and int.Controls:FindFirstChild(s.Key) then 
					int.Controls[s.Key].Value = val 
				end
			end)
		end
	end

	local binds = {"Throttle", "Brake", "SteerLeft", "SteerRight", "ShiftUp", "ShiftDown", "Clutch", "PBrake", "LeanBack"}
	for _, b in ipairs(binds) do
		local node = bindTemplate:Clone()
		node.Name = b
		if node:FindFirstChild("SettingName") then node.SettingName.Text = b end

		local int = player.PlayerGui:FindFirstChild("Interface")
		local currentBindName = activeTune.Controls[b] and activeTune.Controls[b].Name or "None"
		if int and int:FindFirstChild("Controls") and int.Controls:FindFirstChild(b) then currentBindName = int.Controls[b].Value end

		local btn = node:FindFirstChild("KeybindBox")
		if btn then
			btn.Text = currentBindName
			btn.Focused:Connect(function()
				btn:ReleaseFocus()
				btn.Text = "..."
				local conn1, conn2

				local function disconnectAll()
					if conn1 then conn1:Disconnect() end
					if conn2 then conn2:Disconnect() end
				end

				local function cancelBind()
					btn.Text = currentBindName
					disconnectAll()
				end

				local function bindCaptured(key)
					currentBindName = key.Name
					btn.Text = currentBindName
					activeTune.Controls[b] = key
					if int and int:FindFirstChild("Controls") and int.Controls:FindFirstChild(b) then int.Controls[b].Value = key.Name end
					QueueAutoSave() 
					disconnectAll()
				end

				conn1 = UserInputService.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Keyboard then
						if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
							cancelBind()
						else bindCaptured(input.KeyCode) end
					elseif input.UserInputType.Name:find("Gamepad") and input.KeyCode.Name:find("Button") then bindCaptured(input.KeyCode) end
				end)

				conn2 = UserInputService.InputChanged:Connect(function(input)
					if input.UserInputType.Name:find("Gamepad") and input.KeyCode.Name:find("Thumbstick") then bindCaptured(input.KeyCode) end
				end)
			end)
		end

		node.Visible = true
		node.Parent = controlsList
	end
end

local tirePage = pages:FindFirstChild("Tires")
local tireList = tirePage and tirePage:FindFirstChild("TireList")
local tireSliderTemplate = tireList and tireList:FindFirstChild("Template")
local presetTemplate = tireList and tireList:FindFirstChild("PresetTemplate")
if tireSliderTemplate then tireSliderTemplate.Visible = false end
if presetTemplate then 
	presetTemplate.Visible = false 
	if presetTemplate:FindFirstChild("PresetList") and presetTemplate.PresetList:FindFirstChild("Template") then
		presetTemplate.PresetList.Template.Visible = false
	end
end

local function PopulateTires()
	if not tireList then return end
	for _, child in pairs(tireList:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Template" and child.Name ~= "PresetTemplate" then child:Destroy() end
	end
	if not currentBike or not activeTune then return end

	activeTune.TirePreset = activeTune.TirePreset or "AllSeason"
	activeTune.HeatWearPreset = activeTune.HeatWearPreset or "Normal"
	activeTune.GripMultiplier = activeTune.GripMultiplier or 1.0

	if factoryTune.TirePreset == nil then factoryTune.TirePreset = "AllSeason" end
	if factoryTune.HeatWearPreset == nil then factoryTune.HeatWearPreset = "Normal" end
	if factoryTune.GripMultiplier == nil then factoryTune.GripMultiplier = 1.0 end

	local gripNode = tireSliderTemplate:Clone()
	gripNode.Name = "GripMultiplier"
	if gripNode:FindFirstChild("TireStat") then gripNode.TireStat.Text = "Grip Multiplier" end
	gripNode.Visible = true
	gripNode.Parent = tireList

	local sliderBar = gripNode:WaitForChild("TireBarBackground"):FindFirstChild("TireSlider")
	if sliderBar then
		CreateSlider(sliderBar, 0.5, 2.5, activeTune.GripMultiplier, activeTune, "GripMultiplier", "Tire_Grip", function() end)
	end

	local function BuildPresetCategory(categoryName, currentActive, tuneKey, options)
		local node = presetTemplate:Clone()
		node.Name = categoryName
		node.Visible = true
		node.Parent = tireList

		local pList = node:FindFirstChild("PresetList")
		local btnTemp = pList and pList:FindFirstChild("Template")

		if pList and btnTemp then
			for _, opt in ipairs(options) do
				local btn = btnTemp:Clone()
				btn.Name = opt

				local txt = btn:FindFirstChildWhichIsA("TextLabel") or btn
				if txt then txt.Text = opt end
				btn.Visible = true
				btn.Parent = pList

				if opt == currentActive then
					btn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
				else
					btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				end

				btn.MouseButton1Click:Connect(function()
					activeTune[tuneKey] = opt
					for _, c in pairs(pList:GetChildren()) do
						if c:IsA("GuiButton") and c.Name ~= "Template" then
							c.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
						end
					end
					btn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
					QueueAutoSave()
				end)
			end
		end
	end

	BuildPresetCategory("Tire Compounds", activeTune.TirePreset, "TirePreset", {"AllSeason", "Street", "Slicks", "Rally", "Drift"})
	BuildPresetCategory("Heat & Wear Profiles", activeTune.HeatWearPreset, "HeatWearPreset", {"Normal", "Strong", "Weak"})
end

for _, page in pairs(pages:GetChildren()) do if page:IsA("Frame") then page.Visible = false end end
main.Visible = false

local function CheckForBike()
	local interface = player.PlayerGui:FindFirstChild("Interface")
	if interface and interface:FindFirstChild("Bike") and interface.Bike.Value then
		local newBike = interface.Bike.Value
		tuningIcon:setEnabled(true)

		if currentBike ~= newBike then
			currentBike = newBike
			activeTune = require(currentBike.Tuner)

			local stuntModule = interface:FindFirstChild("StuntConfig", true)
			if stuntModule then activeStuntTune = require(stuntModule) else warn("Could not find StuntConfig module!") end
			factoryTune = DeepCopy(activeTune)
			if activeStuntTune then factoryStuntTune = DeepCopy(activeStuntTune) end

			local tData, cData = loadPersonalRemote:InvokeServer(currentBike.Name)
			if tData then
				if tData.MainTune then
					for k, v in pairs(tData.MainTune) do
						if type(v) == "table" and activeTune[k] then
							for subK, subV in pairs(v) do activeTune[k][subK] = subV end
						else activeTune[k] = v end
					end
				end
				if tData.StuntTune and activeStuntTune then
					for k, v in pairs(tData.StuntTune) do
						if type(v) == "table" and activeStuntTune[k] then
							for subK, subV in pairs(v) do activeStuntTune[k][subK] = subV end
						else activeStuntTune[k] = v end
					end
				end
				if tData.Peripherals then
					for k, v in pairs(tData.Peripherals) do activeTune.Peripherals[k] = v end
				end
			end
			if cData then
				for k, v in pairs(cData) do
					if activeTune.Controls[k] then
						pcall(function()
							if v:match("MouseButton") or v == "Touch" then activeTune.Controls[k] = Enum.UserInputType[v]
							else activeTune.Controls[k] = Enum.KeyCode[v] end
						end)
					end
				end
			end

			local int = player.PlayerGui:FindFirstChild("Interface")
			if int and int:FindFirstChild("Controls") then
				for k, v in pairs(activeTune.Controls) do if int.Controls:FindFirstChild(k) then int.Controls[k].Value = v.Name end end
				for k, v in pairs(activeTune.Peripherals) do if int.Controls:FindFirstChild(k) then int.Controls[k].Value = v end end
			end

			RefreshBikePhysics()
			InitializeSliders()
			PopulateGears()
			PopulateWheelieSettings()
			PopulateControls()
			PopulateTires()
			UpdateAllVisualSliders()
		end
	else
		tuningIcon:setEnabled(false)
		tuningIcon:deselect()
		main.Visible = false
		currentBike = nil
		activeTune = nil
		activeStuntTune = nil
	end
end

player.PlayerGui.ChildAdded:Connect(function(child) if child.Name == "Interface" then task.wait(0.1) CheckForBike() end end)
player.PlayerGui.ChildRemoved:Connect(function(child) if child.Name == "Interface" then CheckForBike() end end)

CheckForBike()

for _, btn in pairs(optionsList:GetChildren()) do
	if btn:IsA("GuiButton") then
		btn.MouseButton1Click:Connect(function()
			local reqPass = Premium_Categories[btn.Name]
			if reqPass and not ownedPasses[btn.Name] then
				MarketplaceService:PromptGamePassPurchase(player, reqPass)
				return
			end
			optionsList.Visible = false
			closeBtn.Text = "<"
			for _, page in pairs(pages:GetChildren()) do if page:IsA("Frame") then page.Visible = (page.Name == btn.Name) end end
		end)
	end
end

closeBtn.MouseButton1Click:Connect(function()
	local pageOpen = false
	for _, page in pairs(pages:GetChildren()) do
		if page.Visible then pageOpen = true page.Visible = false break end
	end

	if pageOpen then 
		optionsList.Visible = true 
		closeBtn.Text = "X" 
	else 
		tuningIcon:deselect()
		closeBtn.Text = "X" 
	end
end)

presetNameBox.Visible = false
createPresetBtn.MouseButton1Click:Connect(function() presetNameBox.Visible = not presetNameBox.Visible end)

for _, page in pairs(pages:GetChildren()) do
	if page:IsA("Frame") and page:FindFirstChild("Reset") then
		page.Reset.MouseButton1Click:Connect(function()
			if not currentBike then return end
			if page.Name == "Wheelie" then
				if activeStuntTune and factoryStuntTune then
					for k, v in pairs(DeepCopy(factoryStuntTune)) do activeStuntTune[k] = v end
					PopulateWheelieSettings()
				end
			else
				if activeTune and factoryTune then
					for k, v in pairs(DeepCopy(factoryTune)) do activeTune[k] = v end
					RefreshBikePhysics()
					PopulateGears()
					PopulateControls()
					PopulateTires() 
				end
			end
			UpdateAllVisualSliders()
			QueueAutoSave()
		end)
	end
end

local communityPage = pages:WaitForChild("Community")
local searchBox = communityPage:WaitForChild("SearchBox")
local communityList = communityPage:WaitForChild("CommunityTunesList")
local tuneTemplate = communityList:WaitForChild("Template")
tuneTemplate.Visible = false

local function DetermineLockStatus()
	local isLocked = false
	for category, passId in pairs(Premium_Categories) do
		if category == "Gearing" then
			for i = 2, #activeTune.Ratios do if activeTune.Ratios[i] ~= factoryTune.Ratios[i] then isLocked = true break end end
		elseif category == "Suspension" then
			if activeTune.FSusStiffness ~= factoryTune.FSusStiffness or activeTune.RSusStiffness ~= factoryTune.RSusStiffness then isLocked = true end
		end
	end
	return isLocked
end

local function RenderTuneNode(tuneData)
	if communityList:FindFirstChild(tuneData.TuneCode) then return end
	local uiNode = tuneTemplate:Clone()
	uiNode.Name = tuneData.TuneCode
	uiNode.TuneName.Text = tuneData.TuneName
	uiNode.TuneCode.Text = tuneData.TuneCode
	uiNode.CreatorImage.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tuneData.CreatorId .. "&w=150&h=150"

	if uiNode:FindFirstChild("Locked") then uiNode.Locked.Visible = tuneData.Locked end
	if uiNode:FindFirstChild("Downloads") then uiNode.Downloads.Text = FormatNumber(tuneData.Downloads) end

	uiNode.Visible = true
	uiNode.Parent = communityList

	uiNode.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if tuneData.Locked then
				local ownsAll = true
				for _, id in pairs(Premium_Categories) do
					if not MarketplaceService:UserOwnsGamePassAsync(player.UserId, id) then ownsAll = false break end
				end
				if not ownsAll then searchBox.Text = "Requires Premium Passes!" task.wait(3) searchBox.Text = "" return end
			end

			if tuneData.Settings.MainTune then
				for settingName, value in pairs(tuneData.Settings.MainTune) do
					if type(value) == "table" and activeTune[settingName] then
						for k, v in pairs(value) do activeTune[settingName][k] = v end
					else activeTune[settingName] = value end
				end
			end

			if tuneData.Settings.StuntTune and activeStuntTune then
				for settingName, value in pairs(tuneData.Settings.StuntTune) do
					if type(value) == "table" and activeStuntTune[settingName] then
						for k, v in pairs(value) do activeStuntTune[settingName][k] = v end
					else activeStuntTune[settingName] = value end
				end
			end

			if tuneData.CreatorId ~= player.UserId then incrementRemote:FireServer(tuneData.TuneCode) end

			RefreshBikePhysics()
			PopulateGears()
			PopulateWheelieSettings()
			PopulateTires()
			UpdateAllVisualSliders()
			QueueAutoSave() 

			searchBox.Text = "Tune Applied!" task.wait(2) searchBox.Text = ""
		end
	end)
end

local function RefreshCommunityFeed()
	if not currentBike or isFetchingFeed then return end
	isFetchingFeed = true
	local success, feed = getFeedRemote:InvokeServer(currentBike.Name)
	for _, child in pairs(communityList:GetChildren()) do if child:IsA("Frame") and child.Name ~= "Template" then child:Destroy() end end
	if success and feed then for _, tuneData in ipairs(feed) do RenderTuneNode(tuneData) end end
	isFetchingFeed = false
end

optionsList:WaitForChild("Community").MouseButton1Click:Connect(function() RefreshCommunityFeed() end)

presetNameBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and currentBike and activeTune and not isSaving then
		local tuneName = presetNameBox.Text
		if tuneName == "" then return end
		isSaving = true

		local package, _ = GetActiveTunePackage()
		local isLocked = DetermineLockStatus() 
		local bikeName = currentBike.Name

		presetNameBox.Text = "Saving..."
		local success, codeOrError = saveRemote:InvokeServer(tuneName, bikeName, isLocked, package)

		if success then
			presetNameBox.Text = "Published!" task.wait(2) presetNameBox.Visible = false presetNameBox.Text = "" RefreshCommunityFeed()
		else
			if codeOrError == "LimitReached" then
				presetNameBox.Text = "Max Presets (3/3)!" MarketplaceService:PromptGamePassPurchase(player, InfinitePresetsPass) task.wait(2.5) presetNameBox.Text = ""
			else
				presetNameBox.Text = "Error Saving" task.wait(2) presetNameBox.Text = ""
			end
		end
		isSaving = false
	end
end)

searchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and currentBike then
		local query = searchBox.Text
		if query == "" then return end

		searchBox.Text = "Searching..."
		local success, resultsArray = loadRemote:InvokeServer(query)

		if success and resultsArray and #resultsArray > 0 then
			searchBox.Text = ""
			for _, child in pairs(communityList:GetChildren()) do if child:IsA("Frame") and child.Name ~= "Template" then child:Destroy() end end

			local foundAny = false
			for _, resultData in ipairs(resultsArray) do
				if resultData.BikeModel == currentBike.Name then RenderTuneNode(resultData) foundAny = true end
			end
			if not foundAny then searchBox.Text = "No tunes for your bike!" task.wait(2) searchBox.Text = "" end
		else
			searchBox.Text = "Not Found" task.wait(2) searchBox.Text = ""
		end
	end
end)