--[[
		___      _______                _     
	   / _ |____/ ___/ /  ___ ____ ___ (_)__ 
	  / __ /___/ /__/ _ \/ _ `(_-<(_-</ (_-<
	 /_/ |_|   \___/_//_/\_,_/___/___/_/___/
 						SecondLogic @ Inspare		Mobile Support V3.12 by VanillaEdge
 													https://www.youtube.com/@vanillaedge
]]

AUTOCHASSISVER	= false			-- Auto-detects version (DISABLE IF USING EARLIER 1.6.1/1.6.2/1.6.2.1/1.6.3.1/Motorcycle)
CHASSISVER		= "1.5"		-- Your chassis version (last line of README under Tune, needed if version is listed above)

-- Heads up, this is the last v3 update, I plan to release v4 with 1.7, complete overhaul yet again.

--[[
Suggested Versions: 1.4, 1.5, 1.6.1, 1.6.2.1, 1.6.3, 1.6.3.4, Motorcycle (we dont talk about 1.6.3.2 or .3)
Other Versions: 6.21, 6.32, 6.33, 6.42S, 6.43S, 6.7T, 6.81T, 6.52S2, 1.3, 1.51, 1.6.2, 1.6.3.1

Recommended for 1.6.1: Hop in the drive script and on line 29, add a -- before the code
--]]

-- Main Settings:
UNITS			= "MPH" 		-- Display in KM/H, MPH, or SPS
TRANS_MODE		= "Auto"		-- Auto or Semi on startup, I suggest Auto
TRANS_LOCK		= false			-- Disable other transmission modes, not recommended
IGNITION		= true			-- Enable ignition button (cant press keybinds on mobile shocker)
WHEELIE_ENABLED	= false		-- Wheelie button, for bikes only
HORN_ENABLED	= true 			-- Enable horn
HALF_THROTTLE 	= false			-- Enable half-throttle option (car meets)
HALF_BRAKE 		= false			-- Enable half-brake option (car meets)

-- Lights Settings:
EPICLIGHTS 		= true			-- VG's light plugin (v4 only), https://www.youtube.com/watch?v=GxMr2wSszI0
EPICLOCATION	= script.Parent.Parent:FindFirstChild("EPICLIGHTS_V4")

-- Camera Settings:
CAMERA_SWAPPER	= false			-- Bind button to my camera swapper script, 1.3 and up, https://www.youtube.com/watch?v=xlbyt14M1Ck
CAMSWAPLOCATION = script.Parent.Parent:FindFirstChild("AC6_CameraSwap")

-- Exclude Plugins:
EXCLUDEDNAMES = {				-- Exclude specific plugins from being hidden.
	"Plugin Name", 
	"Plugin Name", 
	"Plugin Name"
}

-- First Person: 				-- (Won't be used if cam_swap enabled)
FP_CAM			= true			-- First-person camera, designed for mobile, old but works
FP_POSITION 	= "Player"	 	-- "Player" or "CamPart", CamPart is better but needs setup
FP_OFFSET		= Vector3.new(0.1, .5, 1)
FP_ROTATION		= Vector3.new(0, 0, 0)

-- Ignition Settings:
IG_ID			= "1022237734"	-- Ignition sound ID
IG_VOLUME		= 1				-- Sound volume
IG_SPEED		= 1				-- Sound speed 
IG_MAX			= 80			-- Max sound distance
IG_MIN			= 20			-- Min sound distance

-- Horn Settings:
HN_ID			= "200530606"	-- Horn sound ID
HN_LOOPED		= true			-- Looping sound
HN_VOLUME		= 1				-- Sound volume
HN_SPEED		= 1				-- Sound speed
HN_MAX			= 130			-- Max sound distance
HN_MIN			= 20			-- Min sound distance

-- Wheelie Settings (Motorcycles Only)
WH_D = 1
WH_TQ = 150
WH_P = 10
WH_MULTIPLIER = 1.5
WH_DIVIDER = 1

-- Stoppie Settings (Motorcycles Only)
ST_D = 15
ST_TQ = 65
ST_P = 10
ST_MULTIPLIER = 1
ST_DIVIDER = 2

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
	
	local values = script.Parent.Parent.Values
	local car = script.Parent.Parent.Car.Value
	local plugins = script.Parent.Parent
	local gui = script.Parent.GUI
	local body = car.Body

	local speed = gui.Centre.Values.Speed
	local psi = gui.Centre.Values.PSI
	local abs = gui.Centre.Values.ABS
	local tcs = gui.Centre.Values.TCS
	local rpm = gui.Centre.Values.RPM
	local lrpm = gui.Centre.RPM.RPM
	local hidden = gui.Hidden.Main
	local horn = gui.Centre.Horn

	local btnDisabled = 0.75

	for _, module in ipairs(car:GetChildren()) do
		if module:IsA("ModuleScript") then
			tune = require(module)
		end
	end
	
	-- // Potential Reset Fix //--
	
	GuiService.TouchControlsEnabled = false
	
	local function onSitChanged(property)
		if property == "Sit" and not humanoid.Sit then
			GuiService.TouchControlsEnabled = true
		end
	end
	
	humanoid.Changed:Connect(onSitChanged)
	
	--// Transmission Mode //--

	local tMode = Instance.new("StringValue")
	tMode.Name = "TRANS_MODE"
	tMode.Value = TRANS_MODE

	local tLock = Instance.new("BoolValue")
	tLock.Name = "TRANS_LOCK"
	tLock.Value = TRANS_LOCK

	tMode.Parent = values
	tLock.Parent = values

	--// Chassis Ver Handler //--

	if AUTOCHASSISVER then		
		CHASSISVER = tostring(require(car["A-Chassis Tune"].README))
		local chassisScript = script.Parent.Simulated:WaitForChild(CHASSISVER, 5)
		if chassisScript then
			chassisScript.Enabled = true
		end
	else
		if CHASSISVER == "6.7T" then CHASSISVER = "6.7" end
		if CHASSISVER == "6.81T" then CHASSISVER = "6.81" end
		if CHASSISVER == "Motorcycle" then CHASSISVER = "1" end

		if CHASSISVER == "1.6" then 
			CHASSISVER = "1.6.3.4"
			warn("Wrong mobile support chassis version configuration, may cause issues") 
		end

		local chassisScript = script.Parent.Simulated:FindFirstChild(CHASSISVER)
		if chassisScript then
			chassisScript.Enabled = true
		end
	end

	local verEvent = script.Parent.Simulated.Events.ChassisVer
	verEvent:FireServer(CHASSISVER)

	--// Hide Plugins //--

	local excluded = {}
	for _, pluginName in ipairs(EXCLUDEDNAMES) do
		local foundPlugin = script.Parent.Parent:FindFirstChild(pluginName)
		if foundPlugin then
			table.insert(excluded, foundPlugin)
		end
	end

	local Types = {
		"Frame", "ImageLabel", "TextLabel", "TextButton",
		"ImageButton", "TextBox", "ScrollingFrame",
		"SurfaceGui"
	}

	local function hideGUIs()
		for _, child in ipairs(script.Parent.Parent:GetChildren()) do
			if not table.find(excluded, child) then
				for _, className in ipairs(Types) do
					if child:IsA("ScreenGui") then
						child.Enabled = false
						break
					end
					if child:IsA(className) then
						child.Visible = false
						break
					end
				end
			end
		end
	end

	hideGUIs()

	local driveReady = values:FindFirstChild("DriveReady")

	while driveReady and not driveReady.Value do
		wait(0.1)  -- lil baby loop ahhaha
	end

	if driveReady then
		hideGUIs()
	end

	script.Parent.Visible = true

	--// Speed Conversion and Display //--

	local speedMeasurements = {
		["KM/H"] = (10/12) * 0.855,
		["MPH"] = (10/12) * (15/28),
		["SPS"] = 1
	}

	local currentSpeedUnit = UNITS
	local speedScaling = speedMeasurements[currentSpeedUnit]

	local function updateSpeedText()
		speed.Text = math.floor(speedScaling * values.Velocity.Value.Magnitude) .. " " .. currentSpeedUnit
	end

	values.Velocity.Changed:Connect(updateSpeedText)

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

	local function rpmUpdate()
		rpm.Text = math.floor(values.RPM.Value)
		if CHASSISVER == "1.6.3" or CHASSISVER == "1.6.3.1" or CHASSISVER == "1.6.3.4" then
			if values.RPM.Value >= tune.ShiftRPM then
				lrpm.BackgroundColor3 = Color3.fromRGB(255, 165, 0)
			elseif values.RPM.Value >= tune.Redline then
				lrpm.BackgroundColor3 = Color3.fromRGB(170, 0, 0)
			else
				lrpm.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			end
		else
			lrpm.BackgroundColor3 = (values.RPM.Value >= tune.PeakRPM) and Color3.fromRGB(170, 0, 0) or Color3.fromRGB(255, 255, 255)
		end
	end

	values.RPM.Changed:Connect(rpmUpdate)

	--// Gear Display //--

	local allGears = { 
		[0] = "N", 
		[-1] = "R" 
	}

	values.Gear.Changed:Connect(function()
		gui.Centre.Values.Gear.Text = allGears[values.Gear.Value] or tostring(values.Gear.Value)
	end)

	gui.Centre.Values.Gear.Text = allGears[values.Gear.Value] or tostring(values.Gear.Value) -- shh no one has to know

	--// Handbrake Colour //--

	values.PBrake.Changed:Connect(function()
		gui.Handbrake.BackgroundColor3 = (values.PBrake.Value == false) and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 0, 0)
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

	-- Someone remind me to stop being lazy and just make a table
	if CHASSISVER == "1.6.1" or CHASSISVER == "1.6.2" or CHASSISVER == "1.6.2.1" or CHASSISVER == "1.6.3" or CHASSISVER == "1.6.3.1" or CHASSISVER == "1.6.3.4" then
		local trackers = {
			TCSTracker = tcsActiveValue,
			ABSTracker = absActiveValue
		}

		local function evaluateChildren(tracker, targetValue)
			local isActive = false
			for _, v in pairs(values[tracker]:GetChildren()) do
				if v.Value > 0.2 then
					isActive = true
					break
				end
			end
			targetValue.Value = isActive
		end

		for trackerName, targetValue in pairs(trackers) do
			if values:WaitForChild(trackerName) then
				evaluateChildren(trackerName, targetValue)
				for _, v in pairs(values[trackerName]:GetChildren()) do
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
				abs.Visible = values.ABSActive and values.ABSActive:IsA("ValueBase") and values.ABSActive.Value or false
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

	if values:FindFirstChild("ABS") then values.ABS.Changed:Connect(updateABS) end
	if values:FindFirstChild("ABSActive") then values.ABSActive.Changed:Connect(updateABS) end
	absActiveValue.Changed:Connect(updateABS)
	if CHASSISVER == "6.21" or CHASSISVER == "6.32" or CHASSISVER == "6.33" then
		gui.Centre.ABSToggle.Visible = false
		gui.Centre.TCSToggle.Size = gui.Centre.Horn.Size
	end

	--// PSI Display //--

	psi.Visible = false -- removed, caused too many issues with compatibility across all versions, code this yourself... blame 1.6 and old old versions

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
	local indLeftBtn = hidden:WaitForChild("Indleft")
	local indRightBtn = hidden:WaitForChild("Indright")

	local function removeImagesFromButtons()
		headlightsBtn.Image = ""
		foglightsBtn.Image = ""
		hazardsBtn.Image = ""
		indLeftBtn.Image = ""
		indRightBtn.Image = ""
	end

	if not EPICLIGHTS then
		removeImagesFromButtons()
	end

	if EPICLIGHTS == true and EPICLOCATION then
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
	else if EPICLIGHTS == true and not EPICLOCATION then
			warn("Wrong mobile support epiclights location configuration")
			removeImagesFromButtons()
		end
	end

	--// ELS //--

	-- removed, delayed release too long with audio bugs, button placeholders still there, maybe you randos can do somethin custom?

	-- // Camera Swapper //--

	if CAMERA_SWAPPER and CAMSWAPLOCATION then
		FP_CAM = false
		local switchCameraButton = gui.Hidden.Main.ViewToggle

		switchCameraButton.Activated:Connect(function()
			CAMSWAPLOCATION.Event:Fire()
		end)
	end

	if CAMERA_SWAPPER and not CAMSWAPLOCATION then
		warn("Wrong mobile support cam swapper location configuration")	
	end

	--// First Person //--

	if FP_CAM and not CAMERA_SWAPPER then
		local Camera = game:GetService("Workspace").CurrentCamera
		local UserInputService = game:GetService("UserInputService")
		local player = game.Players.LocalPlayer
		local character = player.Character or player.CharacterAdded:Wait()
		local switchCameraButton = gui.Hidden.Main.ViewToggle

		local accessories = {}
		local firstPerson = false
		local cameraConnection
		local cameraRotation = FP_ROTATION
		local cameraPart = FP_POSITION == "CamPart" and car.Body.Cam or character.Head

		local function switchCameraView()
			firstPerson = not firstPerson

			if cameraConnection then
				cameraConnection:Disconnect()
				cameraConnection = nil
			end

			Camera.CameraType = firstPerson and Enum.CameraType.Scriptable or Enum.CameraType.Custom
			Camera.CameraSubject = character
			Camera.FieldOfView = firstPerson and 90 or 70

			if firstPerson then
				for _, accessory in pairs(character:GetChildren()) do
					if accessory:IsA("Accessory") then
						table.insert(accessories, accessory)
						accessory.Parent = nil
					end
				end
				cameraConnection = game:GetService("RunService").RenderStepped:Connect(function()
					local cameraCFrame = cameraPart.CFrame
					Camera.CFrame = cameraCFrame:ToWorldSpace(CFrame.new(FP_OFFSET) * CFrame.Angles(cameraRotation.x, cameraRotation.y, cameraRotation.z)) -- might redo idk
				end)
			else
				for _, accessory in pairs(accessories) do
					accessory.Parent = character
				end
				accessories = {}
				cameraRotation = FP_ROTATION
			end
		end

		car.DriveSeat.ChildRemoved:Connect(function(child) 
			if child.Name == "SeatWeld" and child:IsA("Weld") then
				for _, accessory in pairs(accessories) do
					accessory.Parent = character
				end
				accessories = {}
				if firstPerson then
					switchCameraView() -- just to make sure, probably overkill
				end
			end
		end)

		switchCameraButton.Activated:Connect(switchCameraView)

		local function onTouchMoved(touch, processed)
			if firstPerson and not processed then
				local delta = touch.Delta
				cameraRotation = cameraRotation + Vector3.new(0, -delta.X / 350, 0) -- smaller = more sensitive
			end
		end

		UserInputService.TouchMoved:Connect(onTouchMoved)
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

	--// Device Orientation //--

	local isPortrait = game.Workspace.CurrentCamera.ViewportSize.Y > game.Workspace.CurrentCamera.ViewportSize.X

	if isPortrait then
		game.Players.LocalPlayer.PlayerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
		-- had a popup system suggesting player to rotate the screen, it was too tedious to implement.
	end

	--// Wheelie //--

	if WHEELIE_ENABLED then -- don't complain to me if it doesn't work, functionality wise its identical to pc version aka you messed it up, not me.

		gui.Wheelie.Visible = true
		local clock = .0667

		local bike = script.Parent.Parent.Bike.Value
		local wheelie = false
		local WheelieInput = 0
		local KeyWhel = false

		function OnButtonPressed()
			--print("pressed")
			KeyWhel = true
			WheelieInput = 1
		end

		function OnButtonReleased()
			--print("released")
			KeyWhel = false
			WheelieInput = 0
		end

		gui.Wheelie.InputBegan:Connect(OnButtonPressed)
		gui.Wheelie.InputEnded:Connect(OnButtonReleased)

		if not bike.Body.Weight:FindFirstChild("wheelie") then
			gyro = Instance.new("BodyGyro")
			gyro.Name = "wheelie"
			gyro.Parent = bike.Body.Weight
		else
			gyro = bike.Body.Weight.wheelie
		end

		bike.Body.Weight:WaitForChild("wheelie")

		bike.DriveSeat.ChildRemoved:connect(function(child)
			gyro.D = 0
			gyro.MaxTorque = Vector3.new(0,0,0)
			gyro.P = 0
			gyro.cframe = CFrame.new(bike.Body.Weight.CFrame.p,bike.Body.Weight.CFrame.p+bike.Body.Weight.CFrame.lookVector)*CFrame.Angles(0,0,0)
		end)

		WH_DIVIDER = math.max(1,WH_DIVIDER)

		ST_DIVIDER = math.max(1,ST_DIVIDER)

		while wait(clock) do
			if KeyWhel then
				WheelieOutput = -WheelieInput*(values.Throttle.Value-values.Brake.Value)
			else
				WheelieOutput = WheelieInput
			end

			if values.Throttle.Value > .1 then
				gyro.D = WH_D*(-(math.min(WheelieOutput,0))*values.Throttle.Value)
				gyro.MaxTorque = Vector3.new(WH_TQ*(-(math.min(WheelieOutput,0))*values.Throttle.Value),0,0)
				gyro.P = WH_P*(-(math.min(WheelieOutput,0))*values.Throttle.Value)
				gyro.cframe = CFrame.new(bike.Body.Weight.CFrame.p,bike.Body.Weight.CFrame.p+bike.Body.Weight.CFrame.lookVector)*CFrame.Angles((-(math.min(WheelieOutput,0)*WH_MULTIPLIER/WH_DIVIDER)*values.Throttle.Value)-bike.Body.Weight.CFrame.lookVector.Y,0,0)
			elseif values.Brake.Value > .1 then
				gyro.D = ST_D*((math.min(-WheelieOutput,0))*values.Brake.Value)
				gyro.MaxTorque = Vector3.new(ST_TQ*((math.min(-WheelieOutput,0))*values.Brake.Value),0,0)
				gyro.P = ST_P*((math.min(-WheelieOutput,0))*values.Brake.Value)
				gyro.cframe = CFrame.new(bike.Body.Weight.CFrame.p,bike.Body.Weight.CFrame.p+bike.Body.Weight.CFrame.lookVector)*CFrame.Angles(((math.min(-WheelieOutput,0)*ST_MULTIPLIER/ST_DIVIDER)*values.Brake.Value)-bike.Body.Weight.CFrame.lookVector.Y,0,0)
			else
				gyro.D = 0
				gyro.MaxTorque = Vector3.new(0,0,0)
				gyro.P = 0
				gyro.cframe = CFrame.new(bike.Body.Weight.CFrame.p,bike.Body.Weight.CFrame.p+bike.Body.Weight.CFrame.lookVector)*CFrame.Angles(0,0,0)
			end
		end
	end

	--// Ignition //--

	local ignitionSettings = script.Parent.Simulated.Events:WaitForChild("IgnitionSettings")
	local ignitionPlay = script.Parent.Simulated.Events:WaitForChild("IgnitionPlay")

	local hiddenGUI = gui.Hidden
	local centreGUI = gui.Centre

	local isOn = script.Parent.Parent.IsOn

	local function toggleVisibility(visible) -- messy ik, should just go enable all gui elements and exclude specific ones but eh
		hiddenGUI.Ignition.Visible = not visible
		hiddenGUI.IgnExit.Visible = not visible
		hiddenGUI.Open.Visible = visible

		centreGUI.Background.Visible = visible
		centreGUI.ABSToggle.Visible = visible
		centreGUI.Exit.Visible = visible
		centreGUI.Horn.Visible = visible
		centreGUI.TCSToggle.Visible = visible
		centreGUI.Transmission.Visible = visible
		centreGUI.RPM.RPM.Visible = visible
		centreGUI.RPM.RPMBG.Visible = visible
		centreGUI.Values.Gear.Visible = visible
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
		if WHEELIE_ENABLED then gui.Wheelie.Visible = visible end
		if HALF_THROTTLE then gui.HalfThrottle.Visible = visible end
		if HALF_BRAKE then gui.HalfBrake.Visible = visible end
	end

	local function updateVisibility() -- shh
		toggleVisibility(isOn.Value)
	end

	local function onButtonPress()
		local isStarting = script.Parent.Parent:FindFirstChild("Starting")

		if isStarting then 
			isStarting.Value = true -- stupid 1.6, spent half an hour wondering why ison kept looping to false.
		else
			isOn.Value = true
		end

		toggleVisibility(true)
		ignitionSettings:FireServer(IG_ID, IG_VOLUME, IG_SPEED, IG_MAX, IG_MIN)
		ignitionPlay:FireServer()
	end

	hiddenGUI.Ignition.InputBegan:Connect(onButtonPress)
	isOn.Changed:Connect(updateVisibility)

	if not isOn.Value then 
		toggleVisibility(isOn.Value) 
	end
end
