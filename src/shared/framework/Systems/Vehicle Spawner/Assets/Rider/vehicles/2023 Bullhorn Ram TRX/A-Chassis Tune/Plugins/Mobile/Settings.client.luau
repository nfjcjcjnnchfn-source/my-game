-- Main Settings:
local UNITS			= "MPH" 		-- Display in KM/H, MPH, or SPS
local TRANS_MODE		= "Auto"		-- Auto or Semi on startup, I suggest Auto
local TRANS_LOCK		= false			-- Disable other transmission modes, not recommended
local IGNITION		= true			-- Enable ignition button (cant press keybinds on mobile shocker)
local HORN_ENABLED	= true 			-- Enable horn
local HALF_THROTTLE 	= false			-- Enable half-throttle option (car meets)
local HALF_BRAKE 		= false			-- Enable half-brake option (car meets)

-- Interface stuff
local interface = script.Parent.Parent
local EPICLOCATION	= interface:FindFirstChild("EPICLIGHTS_V4")
local FPCAMLOCATION = interface:FindFirstChild("fpCam") and interface:FindFirstChild("fpCam").Event or nil

-- Exclude Plugins:
local EXCLUDEDNAMES = {				-- Exclude specific plugins from being hidden.
}

-- Horn Settings:
local HN_ID			= "75053399665445"	-- Horn sound ID
local HN_LOOPED		= true			-- Looping sound
local HN_VOLUME		= 1				-- Sound volume
local HN_SPEED		= 1				-- Sound speed
local HN_MAX			= 130			-- Max sound distance
local HN_MIN			= 20			-- Min sound distance

-----------------------------------------------------------------------------------

local userInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local lastInput = userInputService:GetLastInputType()

if userInputService.TouchEnabled or lastInput == Enum.UserInputType.Touch then

	local player = Players.LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")

	local values = interface.Values
	local velocityVal = values.Velocity
	local gearVal = values.Gear
	local pbrakeVal = values.PBrake
	local rpmVal = values.RPM
	local car = interface.Car.Value
	local tune = require(car["A-Chassis Tune"])
	local plugins = interface
	local gui = script.Parent.GUI
	local body = car.Body

	local speed = gui.Centre.Values.Speed
	local psi = gui.Centre.Values.PSI
	local abs = gui.Centre.Values.ABS
	local esc = gui.Centre.Values.ESC
	local tcs = gui.Centre.Values.TCS
	local rpm = gui.Centre.Values.RPM
	local lrpm = gui.Centre.RPM.RPM
	local hidden = gui.Hidden.Main
	local horn = gui.Centre.Horn

	local btnDisabled = 0.75

	--// Transmission Mode //--

	local tMode = Instance.new("StringValue")
	tMode.Name = "TRANS_MODE"
	tMode.Value = TRANS_MODE

	local tLock = Instance.new("BoolValue")
	tLock.Name = "TRANS_LOCK"
	tLock.Value = TRANS_LOCK

	tMode.Parent = values
	tLock.Parent = values

	--// Hide Plugins //--

	local excluded = {}
	for _, pluginName in EXCLUDEDNAMES do
		local foundPlugin = interface:FindFirstChild(pluginName)
		if foundPlugin then
			table.insert(excluded, foundPlugin)
		end
	end

	local function hideGUIs()
		for _, child in interface:GetChildren() do
			if child:IsA("GuiObject") and not table.find(excluded, child)  then
				child.Visible = false
			end
		end
	end

	hideGUIs()

	local driveReady = values:FindFirstChild("DriveReady")

	while driveReady and not driveReady.Value do
		task.wait(0.1)  -- lil baby loop ahhaha
	end

	if driveReady then
		hideGUIs()
	end

	script.Parent.Visible = true
	script.Parent.Simulated.Events.ChassisVer:FireServer()

	--// Speed Conversion and Display //--

	local speedMeasurements = {
		["KM/H"] = (10/12) * 1.09728,
		["MPH"] = (10/12) * (60/88),
		["SPS"] = 1
	}

	local currentSpeedUnit = UNITS
	local speedScaling = speedMeasurements[currentSpeedUnit]

	local function updateSpeedText()
		speed.Text = math.floor(speedScaling * velocityVal.Value.Magnitude) .. " " .. currentSpeedUnit
	end

	velocityVal.Changed:Connect(updateSpeedText)

	local speedUnitMappings = {
		["KM/H"] = "MPH",
		["MPH"] = "SPS",
		["SPS"] = "KM/H"
	}

	local function changeSpeedUnits()
		currentSpeedUnit = speedUnitMappings[currentSpeedUnit]
		speedScaling = speedMeasurements[currentSpeedUnit]
		updateSpeedText()
	end

	speed.InputBegan:Connect(changeSpeedUnits)

	--// RPM Display //--

	local redlineInv = 1 / tune.Redline
	local isFlashingRPM = false
	local flashInterval = 0.1 -- How fast the bar blinks, in seconds

	local function rpmUpdate()
		local currentRPM = rpmVal.Value
		rpm.Text = math.floor(rpmVal.Value)

		-- 1. Calculate and apply the new size on every update
		local scaleRatio = math.clamp(currentRPM * redlineInv, 0, 1) -- Get a value from 0 to 1
		local newScaleX = scaleRatio * 0.371 -- Map the 0-1 ratio to the target size range (0 to 0.371)

		-- Apply the new size, preserving the existing Y scale and offset
		lrpm.Size = UDim2.new(newScaleX, 0, lrpm.Size.Y.Scale, lrpm.Size.Y.Offset)


		-- Handle the color and flashing logic
		if currentRPM >= tune.ShiftRPM and not isFlashingRPM then
			isFlashingRPM = true
			task.spawn(function()
				while currentRPM >= tune.ShiftRPM do
					if currentRPM >= tune.Redline then
						lrpm.BackgroundColor3 = Color3.fromRGB(170, 0, 0) -- Redline flash color
					else
						lrpm.BackgroundColor3 = Color3.fromRGB(255, 165, 0) -- Shift flash color
					end
					task.wait(flashInterval)
					currentRPM = rpmVal.Value
					if not (currentRPM >= tune.ShiftRPM) then break end
					lrpm.BackgroundColor3 = Color3.fromRGB(50, 50, 50) 
					task.wait(flashInterval)
					currentRPM = rpmVal.Value
				end
				isFlashingRPM = false
			end)

		elseif not isFlashingRPM then
			-- This is the normal, non-flashing color logic. It only runs if the flashing coroutine isn't active.
			if currentRPM >= tune.Redline then
				lrpm.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
			elseif currentRPM >= tune.ShiftRPM then
				lrpm.BackgroundColor3 = Color3.fromRGB(255, 165, 0)
			else
				lrpm.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
	end

	-- Connect the function to the RPM Changed event
	values.RPM.Changed:Connect(rpmUpdate)

	--// Gear Display //--

	local allGears = { 
		[0] = "N", 
		[-1] = "R" 
	}

	gearVal.Changed:Connect(function()
		gui.Centre.Values.Gear.Text = allGears[gearVal.Value] or tostring(gearVal.Value)
	end)

	gui.Centre.Values.Gear.Text = allGears[gearVal.Value] or tostring(gearVal.Value) -- shh no one has to know

	--// Handbrake Colour //--

	pbrakeVal.Changed:Connect(function()
		gui.Handbrake.BackgroundColor3 = (pbrakeVal.Value == false) and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 0, 0)
	end)

	--// Transmission Display //--

	local allModes = {
		["Auto"] = "Auto",
		["Semi"] = "Semi",
		["Manual"] = "Manual"
	}
	values.TransmissionMode.Changed:Connect(function()
		gui.Centre.Transmission.Text = allModes[values.TransmissionMode.Value] or values.TransmissionMode.Value
	end)

	--// 1.6 TCS ABS Support //--

	local tcsActiveValue = Instance.new("BoolValue")
	tcsActiveValue.Parent = script

	local absActiveValue = Instance.new("BoolValue")
	absActiveValue.Parent = script
	
	local escActiveValue = Instance.new("BoolValue")
	escActiveValue.Parent = script

	local trackers = {
		TCSTracker = tcsActiveValue,
		ABSTracker = absActiveValue,
		ESCTracker = escActiveValue
	}

	local function evaluateChildren(tracker, targetValue)
		local isActive = false
		for _, v in values[tracker]:GetChildren() do
			if v.Value > 0.2 then
				isActive = true
				break
			end
		end
		targetValue.Value = isActive

		for trackerName, targetValue in trackers do
			if values:WaitForChild(trackerName) then
				evaluateChildren(trackerName, targetValue)
				for _, v in values[trackerName]:GetChildren() do
					v.Changed:Connect(function()
						evaluateChildren(trackerName, targetValue)
					end)
				end
			end
		end
	end

	--// TCS Indicator //--

	local function updateTCS()
		if tcsActiveValue and tcsActiveValue.Value then
			tcs.TextColor3 = Color3.new(1, 1, 1)
			tcs.TextStrokeColor3 = Color3.new(1, 170/255, 0)
			tcs.Visible = true
		elseif tune.TCSEnabled then
			if values.TCS.Value then
				tcs.TextColor3 = Color3.new(1, 1, 1)
				tcs.TextStrokeColor3 = Color3.new(1, 170/255, 0)
				tcs.Visible = values.TCSActive.Value
			else
				tcs.Visible = true
				tcs.TextColor3 = Color3.new(1, 0, 0)
				tcs.TextStrokeColor3 = Color3.new(1, 0, 0)
			end
		else
			tcs.Visible = false
		end
	end

	updateTCS()
	values.TCS.Changed:Connect(updateTCS)
	values.TCSActive.Changed:Connect(updateTCS) 
	tcsActiveValue.Changed:Connect(updateTCS)

	--// ABS Indicator //--

	local function updateABS()
		if absActiveValue.Value then
			abs.TextColor3 = Color3.new(1, 1, 1)
			abs.TextStrokeColor3 = Color3.new(1, 170/255, 0)
			abs.Visible = true
		elseif tune.ABSEnabled then
			if values.ABS.Value then
				abs.TextColor3 = Color3.new(1, 1, 1)
				abs.TextStrokeColor3 = Color3.new(1, 170/255, 0)
				abs.Visible = values.ABSActive.Value
			else
				abs.Visible = true
				abs.TextColor3 = Color3.new(1, 0, 0)
				abs.TextStrokeColor3 = Color3.new(1, 0, 0)
			end
		else
			abs.Visible = false
		end
	end

	updateABS()

	values.ABS.Changed:Connect(updateABS)
	values.ABSActive.Changed:Connect(updateABS)
	absActiveValue.Changed:Connect(updateABS)
	
	--// ESC Indicator //--

	local function updateESC()
		if escActiveValue.Value then
			esc.TextColor3 = Color3.new(1, 1, 1)
			esc.TextStrokeColor3 = Color3.new(1, 170/255, 0)
			esc.Visible = true
		elseif tune.ESCEnabled then
			if values.ESC.Value then
				esc.TextColor3 = Color3.new(1, 1, 1)
				esc.TextStrokeColor3 = Color3.new(1, 170/255, 0)
				esc.Visible = values.ESCActive.Value
			else
				esc.Visible = true
				esc.TextColor3 = Color3.new(1, 0, 0)
				esc.TextStrokeColor3 = Color3.new(1, 0, 0)
			end
		else
			esc.Visible = false
		end
	end

	updateESC()

	values.ESC.Changed:Connect(updateESC)
	values.ESCActive.Changed:Connect(updateESC)
	escActiveValue.Changed:Connect(updateESC)
	--// PSI Display //--

	if tune.Turbochargers > 0 or tune.Superchargers > 0 then
		psi.Visible = true
		values.Boost.Changed:Connect(function()
			psi.Text = string.format("%.1f PSI", values.Boost.Value)
		end)
	end

	--// Bar //--

	local function ToggleTabVisibility()
		gui.Hidden.Main.Visible = not gui.Hidden.Main.Visible
		gui.Hidden.Open.Visible = not gui.Hidden.Main.Visible
	end

	gui.Hidden.Open.InputBegan:Connect(ToggleTabVisibility)
	gui.Hidden.Main.Close.InputBegan:Connect(ToggleTabVisibility)

	--// Half Inputs //--

	gui.HalfThrottle.Visible = not HALF_THROTTLE
	gui.HalfBrake.Visible = not HALF_BRAKE

	--// Epiclights //--

	local headlightsBtn = hidden:WaitForChild("Headlights")
	local foglightsBtn = hidden:WaitForChild("Foglights")
	local hazardsBtn = hidden:WaitForChild("Hazards")
	local runningBtn = hidden:WaitForChild("Running")
	local indLeftBtn = hidden:WaitForChild("Indleft")
	local indRightBtn = hidden:WaitForChild("Indright")

	if EPICLOCATION then
		local epicevent = car:WaitForChild("LIGHTS")
		local epicScript = EPICLOCATION.EpicLights
		local epicGUI = epicScript.Parent.GUI
		local epicSounds = epicScript.Parent.Sounds
		local epicValues = epicevent.Values
		local lState = epicValues.Lights.Value

		function doTween(i, t, es, ed, pt)
			TweenService:Create(i, TweenInfo.new(t, es, ed), pt):Play()
		end		

		local function headlights(Touch, GPE)
			lState = lState + 1
			if lState > 2 then
				lState = 0
			end
			epicevent:FireServer("Lights", lState)
			if lState == 0 then
				doTween(epicGUI.HighBeams, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 1})
				if epicValues.Fogs.Value then
					doTween(epicGUI.FogLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 1})
					epicevent:FireServer("Fogs", epicValues.Fogs.Value, true)
				end
			elseif lState == 1 then
				doTween(epicGUI.LowBeams, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 0})
				if epicValues.Fogs.Value then
					doTween(epicGUI.FogLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 0})
					epicevent:FireServer("Fogs", epicValues.Fogs.Value, false)
				end
			elseif lState == 2 then
				doTween(epicGUI.LowBeams, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 1})
				doTween(epicGUI.HighBeams, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 0})
			end
		end
		headlightsBtn.InputBegan:Connect(headlights)

		local function foglights(Touch, GPE)
			local val
			if epicValues.Fogs.Value then
				val = false
				doTween(epicGUI.FogLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 1})
				epicevent:FireServer("Fogs", val, false)
			else
				val = true
				if lState > 0 then
					doTween(epicGUI.FogLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 0})
				end	
				epicevent:FireServer("Fogs", val, false)
			end
		end
		foglightsBtn.InputBegan:Connect(foglights)

		local function hazards(Touch, GPE)
			epicScript.StackOn:Play()
			local val
			if epicValues.Indicators.Hazard.Value then
				val = false
			else
				val = true
			end
			epicevent:FireServer("Signal", "Hazard", val)
		end
		hazardsBtn.InputBegan:Connect(hazards)

		local function indLeft(Touch, GPE)
			epicScript.StackOn:Play()
			local val
			if epicValues.Indicators.Left.Value then
				val = false
				epicSounds.IndOff:Play()
			else
				val = true
				epicSounds.IndOn:Play()
			end
			epicevent:FireServer("Signal", "Left", val)
		end
		indLeftBtn.InputBegan:Connect(indLeft)

		local function indRight(Touch, GPE)
			epicScript.StackOn:Play()
			local val
			if epicValues.Indicators.Right.Value then
				val = false
				epicSounds.IndOff:Play()
			else
				val = true
				epicSounds.IndOn:Play()
			end
			epicevent:FireServer("Signal", "Right", val)
		end
		indRightBtn.InputBegan:Connect(indRight)

		local function running(Touch, GPE)
			-- Get direct references to the car parts needed for visual updates
			-- These paths are relative to the main EpicLights script location
			local gauges = car.Body.gauges
			local buttons = car.Body.LightableButtons:GetChildren()
			local misc = car.Misc

			-- Determine the new state by inverting the current value
			local newState = not epicValues.Running.Value

			if newState then -- This block contains the logic to TURN ON the running lights
				for _, v in {misc.Tach.Parts.Needle, misc.Tach.Parts.needle2} do
					v.Material = Enum.Material.Neon
				end
				gauges.running.Decal.Transparency = 0.03
				gauges.running:SetAttribute("On", true)
				doTween(epicGUI.ParkLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 0})
			else -- This block contains the logic to TURN OFF the running lights
				for _, v in {misc.Speedo.Tach.Needle, misc.Tach.Parts.needle2} do
					v.Material = Enum.Material.SmoothPlastic
				end
				gauges.running.Decal.Transparency = 1
				gauges.running:SetAttribute("On", false)
				doTween(epicGUI.ParkLights, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {ImageTransparency = 1})
			end

			-- Fire the server event, passing the current headlight state and the new running light state
			epicevent:FireServer("Lights", lState, newState)
		end

		-- Connect the new function to the running lights button
		runningBtn.InputBegan:Connect(running)
	end

	--// First Person //--

	if FPCAMLOCATION then

		local switchCameraButton = gui.Hidden.Main.ViewToggle
		local function switchCameraView()
			FPCAMLOCATION:Fire()
		end

		switchCameraButton.Activated:Connect(switchCameraView)
	end
	
	

	--// Horn //--

	if HORN_ENABLED then
		local hornSettings = script.Parent.Simulated.Events:WaitForChild("HornSettings")
		local hornOn = script.Parent.Simulated.Events:WaitForChild("HornOn")
		local hornOff = script.Parent.Simulated.Events:WaitForChild("HornOff")

		hornSettings:FireServer(HN_ID, HN_LOOPED, HN_VOLUME, HN_SPEED, HN_MAX, HN_MIN)

		local function mobileHorn(Touch, GPE)
			if Touch.UserInputState == Enum.UserInputState.Begin then
				hornOn:FireServer()
			else
				hornOff:FireServer()
			end
		end
		horn.InputBegan:Connect(mobileHorn)
		horn.InputEnded:Connect(mobileHorn)
	end

	if not HORN_ENABLED then
		horn.BackgroundTransparency = btnDisabled
	end

	--// Ignition //--

	local hiddenGUI = gui.Hidden
	local centreGUI = gui.Centre

	local isOn = interface.IsOn
	local isStarting = isOn.Starting

	local function toggleVisibility(visible) -- messy ik, should just go enable all gui elements and exclude specific ones but eh
		hiddenGUI.Ignition.Visible = not visible
		hiddenGUI.IgnExit.Visible = not visible
		hiddenGUI.Open.Visible = visible

		centreGUI.Background.Visible = visible
		centreGUI.ABSToggle.Visible = visible
		centreGUI.Exit.Visible = visible
		centreGUI.Horn.Visible = visible
		centreGUI.ESCToggle.Visible = visible
		centreGUI.TCSToggle.Visible = visible
		centreGUI.Transmission.Visible = visible
		centreGUI.RPM.RPM.Visible = visible
		centreGUI.RPM.RPMBG.Visible = visible
		centreGUI.gearVal.Visible = visible
		centreGUI.Values.PSI.Visible = visible
		centreGUI.Values.RPM.Visible = visible
		centreGUI.Values.Speed.Visible = visible
		gui.Handbrake.Visible = visible
		gui.FullThrottle.Visible = visible
		gui.FullBrake.Visible = visible
		gui.Left.Visible = visible
		gui.Right.Visible = visible
		gui.ShiftUp.Visible = visible
		gui.ShiftDown.Visible = visible
		if HALF_THROTTLE then gui.HalfThrottle.Visible = visible end
		if HALF_BRAKE then gui.HalfBrake.Visible = visible end
	end

	local function updateVisibility() -- shh
		toggleVisibility(isOn.Value)
	end

	local function onButtonPress()
		isStarting.Value = true
		toggleVisibility(true)

	end

	hiddenGUI.Ignition.InputBegan:Connect(onButtonPress)
	isOn.Changed:Connect(updateVisibility)

	if not isOn.Value then 
		toggleVisibility(isOn.Value) 
	end

end