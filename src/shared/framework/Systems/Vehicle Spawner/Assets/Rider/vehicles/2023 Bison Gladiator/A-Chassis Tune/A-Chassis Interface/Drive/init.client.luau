--!native
--!optimize 2
local math_exp = math.exp
local math_abs = math.abs
local math_max = math.max
local math_clamp = math.clamp
local math_sign = math.sign
local math_min = math.min 	
local math_ceil = math.ceil
local CFrame_lookAt = CFrame.lookAt
local CFrame_new = CFrame.new
local CFrame_Angles = CFrame.Angles
local vector_create = vector.create
local vector_magnitude = vector.magnitude
local vector_dot = vector.dot
local table_insert = table.insert
local table_remove = table.remove
local table_find = table.find
local Instance_new = Instance.new

local workspace = workspace
local tick = tick

local math_huge = math.huge
local math_pi = math.pi
local ZERO_VECTOR = vector.zero
local ZERO_CFRAME = CFrame_new(0,0,0)
local FORWARD_VECTOR = vector_create(1, 0, 0)

local BEGIN_STATE = Enum.UserInputState.Begin
local END_STATE = Enum.UserInputState.End

local TOUCH_INPUT = Enum.UserInputType.Touch
local MOUSE_1_TYPE = Enum.UserInputType.MouseButton1
local MOUSE_2_TYPE = Enum.UserInputType.MouseButton2
local GAMEPAD_TYPES = {[Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true, [Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true, [Enum.UserInputType.Gamepad5] = true, [Enum.UserInputType.Gamepad6] = true, [Enum.UserInputType.Gamepad7] = true, [Enum.UserInputType.Gamepad8] = true}

local FrontWheelNames = {F = true, FR = true, FL = true}
local RearWheelNames = {R = true, RR = true, RL = true}
local LeftWheelNames = {FL = true, RL = true}
local ValidWheelNames = {F = true, FR = true, FL = true, R = true, RR = true, RL = true}

local FL = "FL"
local FR = "FR"
local RL = "RL"
local RR = "RR"
local F = "F"
local R = "R"
local OppositeNames = {FL = "FR", RL = "RR", FR = "FL", RR = "RL"}




--[[	
		             _____ _                   _     
	     /\         / ____| |                 (_)    
	    /  \ ______| |    | |__   __ _ ___ ___ _ ___ 
	   / /\ \______| |    | '_ \ / _` / __/ __| / __|
	  / ____ \     | |____| | | | (_| \__ \__ \ \__ \
	 /_/    \_\     \_____|_| |_|\__,_|___/___/_|___/
	 Version 1.7
--]]

--[[START]]
script.Parent:WaitForChild("Car")
script.Parent:WaitForChild("IsOn")
script.Parent:WaitForChild("ControlsOpen")
script.Parent:WaitForChild("Values")

--[[Blocks]]
local VirtualInputEnabled = true

--[[Dependencies]]
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ChatWindowConfiguration = game:GetService("TextChatService"):FindFirstChild("ChatInputBarConfiguration") -- some might not use textchatservice. hence the findfirstchild
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local car = script.Parent.Car.Value
local values = script.Parent.Values
local tuneLocation = car["A-Chassis Tune"]
local _Tune = require(tuneLocation)
local Units = require(tuneLocation.README.Units)
local ver=require(tuneLocation.README)
local VirtualInput = script:FindFirstChild("VirtualInput")

player.PlayerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local GlobalTemperature = workspace:GetAttribute("GlobalTemperature") or 22

if _Tune.Mobile then
	GuiService.TouchControlsEnabled = false
end
local LastInputWasMobile = UserInputService:GetLastInputType() == TOUCH_INPUT

-- Value Instance Caching
local valueCache = {
	AutoClutchValue = values.AutoClutch,
	ClutchValue = values.Clutch,
	GearValue = values.Gear,
	TransmissionModeValue = values.TransmissionMode,
	CurrentRatioValue = values.CurrentRatio,
	RPMValue = values.RPM,
	BoostValue = values.Boost,
	BoostTurboValue = values.BoostTurbo,
	BoostSuperValue = values.BoostSuper,
	HpNaturalValue = values.HpNatural,
	HpElectricValue = values.HpElectric,
	HpTurboValue = values.HpTurbo,
	HpSuperValue = values.HpSuper,
	HpBoostedValue = values.HpBoosted,
	HorsepowerValue = values.Horsepower,
	TqNaturalValue = values.TqNatural,
	TqElectricValue = values.TqElectric,
	TqTurboValue = values.TqTurbo,
	TqSuperValue = values.TqSuper,
	TqBoostedValue = values.TqBoosted,
	TorqueValue = values.Torque,
	ThrottleValue = values.Throttle,
	InputThrottleValue = values.InputThrottle,
	BrakeValue = values.Brake,
	InputBrakeValue = values.Brake,
	SteerCValue = values.SteerC,
	SteerTValue = values.SteerT,
	MouseSteerOnValue = values.MouseSteerOn,
	PBrakeValue = values.PBrake,
	VelocityValue = values.Velocity,
	AverageRotSpeedValue = values.AverageRotSpeed,
	AccelerationValue = values.Acceleration,
	CenterValue = values.Center,
	TCSValue = values.TCS,
	TCSActiveValue = values.TCSActive,
	TCSAmtValue = values.TCSAmt,
	ABSValue = values.ABS,
	ABSActiveValue = values.ABSActive,
	ABSAmtValue = values.ABSAmt,
	ESCValue = values.ESC,
	ESCActiveValue = values.ESCActive,
	ESCAmtValue = values.ESCAmt,
	CSValue = values.CS,
	CSActiveValue = values.CSActive,
	CSAmtValue = values.CSAmt,
	ControlsOpenValue = script.Parent.ControlsOpen,

	TCSTrackerFolder = values.TCSTracker,
	ABSTrackerFolder = values.ABSTracker,
	ESCTrackerFolder = values.ESCTracker,
	WheelSpeedsFolder = values.WheelSpeeds,

	Jump = script.Parent.Mobile.GUI.Jump
}

--[[Output Scaling Factor]]
local FBrakeForce =_Tune.BrakeForce * 9.80665 * Units.Force_N*_Tune.BrakeBias--luaint edit, conversion to SI unit Detomiks
local RBrakeForce =_Tune.BrakeForce * 9.80665 * Units.Force_N*(1-_Tune.BrakeBias)--luaint edit
local PBrakeForceF = _Tune.PBrakeForce * 9.80665 * Units.Force_N*_Tune.PBrakeBias
local PBrakeForceR = _Tune.PBrakeForce * 9.80665 * Units.Force_N*(1-_Tune.PBrakeBias)
local EBrakeForce = _Tune.EBrakeForce
local SteerOuter  = _Tune.SteerOuter--luaint edit
local SteerInner  = _Tune.SteerInner--luaint edit
local RSteerOuter = _Tune.RSteerOuter
local RSteerInner = _Tune.RSteerInner

local precalc = {
	LENGTH_MM_1000 = Units.Length_mm*0.001,
	IdleRPM_1000 = _Tune.IdleRPM *0.001,
	PeakTorqueRPM_1000 = _Tune.PeakTorqueRPM *0.001,
	Redline_1000 = _Tune.Redline *0.001,
	Redline_100 = _Tune.Redline +100,
	VVLRPM_1000 = _Tune.VVLRPM *0.001,
	VVLCombinedRPM_1000 = (_Tune.VVLRPM + _Tune.VVLTime) *0.001,
	ERedline_1000 = _Tune.E_Redline *0.001,
	ETransitionRPM_1000 = _Tune.E_TransitionRPM *0.001,
	SPeakRPM_1000 = _Tune.S_PeakRPM *0.001,
	TPeakRPM_1000 = _Tune.T_PeakRPM *0.001,
	InvRedlineTorqueCurve = 1 / _Tune.RedlineTorqueCurve,
	InvSRedlineCurve = 1 / _Tune.S_RedlineCurve,
	InvTCurve = 1 / _Tune.T_Curve,
	RedlineBounceTarget = _Tune.Redline - _Tune.RevBounce,
	IdleRPMPadded = _Tune.IdleRPM + (_Tune.IdlePadding or 0),
	TSIZE_100 = (100/_Tune.T_Size),
	TSIZE_10 = (10/_Tune.T_Size),
	HPLimit = _Tune.HPLimit > 0 and _Tune.HPLimit or math_huge,
	TCSLimitFactor = 1 - (_Tune.TCSLimit *0.01),
	ABSLimitFactor = 1 - (_Tune.ABSLimit *0.01),
	IdleThrottle_100 = _Tune.IdleThrottle *0.01,
	ShiftThrot_100 = _Tune.ShiftThrot *0.01,
	ClutchEngage_100 = _Tune.ClutchEngage *0.01,
	ClutchEngageFactor = (1-(_Tune.ClutchEngage*0.01)),
	SUB_REDLINE_REVBOUNCE = _Tune.Redline-_Tune.RevBounce,

	PI_2_ANGLE = CFrame_Angles(math_pi*0.5,0,0),
	Velocity_mdivs_36 = Units.Velocity_mdivs/3.6,
	InvSteerSpeedDecay = 1 / _Tune.SteerSpeedDecay,
	InvSteerDecay = 1 / _Tune.SteerDecay,
	InvRSteerDecay = 1 / _Tune.RSteerDecay,
	cDZone_R = _Tune.Peripherals.ControlRDZone*0.01 > 0.99 and 0.99 or _Tune.Peripherals.ControlRDZone*0.01,
	cDZone_L = _Tune.Peripherals.ControlLDZone*0.01 > 0.99 and 0.99 or _Tune.Peripherals.ControlLDZone*0.01,
	mdZone = _Tune.Peripherals.MSteerDZone*0.01,
	mdZone_1 = (1-_Tune.Peripherals.MSteerDZone*0.01),
	MSTEER_WIDTH_200 = _Tune.Peripherals.MSteerWidth*0.005,
	MIN_STEER_SPEED_100_1 = 1-(_Tune.MinSteerSpeed*0.01), 
	MIN_STEER_100_1 = 1-(_Tune.MinSteer*0.01),
	SteerSmoothingFactor = 1/(_Tune.SteerSmoothing < 0.001 and 0.001 or _Tune.SteerSmoothing),
	FDIFF_PRELOAD_10 = _Tune.FDiffPreload *0.1,
	RDIFF_PRELOAD_10 = _Tune.RDiffPreload *0.1,
	FDIFF_POWER_100 = _Tune.FDiffPower *0.01,
	FDIFF_COAST_100 = _Tune.FDiffCoast *0.01,
	RDIFF_POWER_100 = _Tune.RDiffPower *0.01,
	RDIFF_COAST_100 = _Tune.RDiffCoast *0.01,

	CSAmt = (_Tune.CSAmt*0.01) * 0.01,
	CSAmt_100 = _Tune.CSAmt*0.01,
	CSTEER_THRESH_100 = _Tune.CSSteerThresh*0.01,
	ESCGravityFactor = 1 / ((_Tune.GravComp>0 and _Tune.GravComp or workspace.Gravity) * (Units.Length_mm*0.001)),
	UpShiftRPM = (_Tune.ShiftRPM+_Tune.AutoUpThresh),
	DownShiftRPM = (_Tune.ShiftRPM-_Tune.AutoDownThresh),
	ESCThrottle_100 = (_Tune.ESCThrottle*0.01),
	ESCBrake_100 = _Tune.ESCBrake*0.01,
	GAS_CONST = -9.80665 * 0.0289644 / 8.3142,
	INV_5_252 = 1/5.252,
	INV_CDZONE_R = 1/(1-(_Tune.Peripherals.ControlRDZone*0.01 > 0.99 and 0.99 or _Tune.Peripherals.ControlRDZone*0.01)),
	INV_CDZONE_L = 1/(1-(_Tune.Peripherals.ControlLDZone*0.01 > 0.99 and 0.99 or _Tune.Peripherals.ControlLDZone*0.01)),
	INV_RSTEER_SPEED = 1/_Tune.RSteerSpeed,
	INV_Velocity_mdivs_36 = 1/(Units.Velocity_mdivs/3.6),
	INV_REDLINE = 1/_Tune.Redline
}

local _NextTransMode = {}
for i, mode in _Tune.TransModes do
	local nextIndex = (i % #_Tune.TransModes) + 1
	_NextTransMode[mode] = _Tune.TransModes[nextIndex]
end

local _IsOn = _Tune.AutoStart and (_Tune.Engine or _Tune.Electric)
local IsOnValue = script.Parent.IsOn
IsOnValue.Value = _IsOn
local _Starting = false
local StartingValue = IsOnValue.Starting

local _GSteerT=0
local _GSteerC=0

local _GThrot=0
local _InThrot=0
local _IThrot=0
local _GBrake=0
local _InBrake=0
local _IBrake=0

local _GClutch = 0
local _ClPressing = false
local _PlayerClutch = false
local _Clutch = 0
local _ClutchKick = 0
local _ClutchModulate = 0
local _AutoClutch = true
valueCache.AutoClutchValue.Value = _AutoClutch

local ParkingGearEnabled = _Tune.Ratios[1] == 0
local ParkingGearOffset = ParkingGearEnabled and 1 or 0
local _RPM = _Tune.IgnitionRPM
local _OutTorque = 0
local _CGear = ParkingGearOffset == 1 and -2 or 0
local _ShiftUp = false
local _ShiftDn = false
local _Shifting = false
local _spLimit = 0

local engine = tuneLocation.README:FindFirstChild("CustomEngine") and require(tuneLocation.README:FindFirstChild("CustomEngine")) or nil

local _Boost = 0
local _TBoost = 0
local _SBoost = 0

local _HP = 0
local _TQ = 0
local _NH = 0
local _NT = 0
local _EH = 0
local _ET = 0
local _TH = 0
local _TT = 0
local _SH = 0
local _ST = 0
local _BH = 0
local _BT = 0

local _CVTRatio = _Tune.CVTMaxRatio
local _CurrentRatio = _Tune.Ratios[_CGear+2+ParkingGearOffset]
local _FlywheelEnergy = 0
local _TorqueVector = _Tune.TorqueVector

local _TMode = _Tune.TransModes[1]

local _MSteer = false
local _SteerL = false
local _SteerR = false
local _PBrake = tuneLocation["A-Chassis Interface"].Values.PBrake.Value

local _TCSTracker = {}
local _TCS = _Tune.TCSEnabled
local _TCSActive = false
local _TCSAmt = 0

local _ABSTracker = {}
local _ABS = _Tune.ABSEnabled
local _ABSActive = false
local _ABSAmt = 0

local _ESCTracker = {}
local _ESC = _Tune.ESCEnabled and _Tune.TCSEnabled
local _ESCActive = false
local _ESCAmt = 0

local _CS = _Tune.CSEnabled
local _CSActive = false
local _CSAmt = 0

local FlipWait=tick()
local FlipDB=false

local _InControls = false
local LastInputWasGamepad = GAMEPAD_TYPES[UserInputService:GetLastInputType()]

local revLimiting = false

local Drive={}

local _WheelSpeedsTable = {}
local _WheelSpeeds = {}

local _OldVelocity = ZERO_VECTOR
local _AvgWheelSpeed = 0
local driveWheelSpeed = 0
local maxSpin = 0
local _Acceleration = ZERO_VECTOR
local _Velocity = ZERO_VECTOR
local _VelocityMagnitude = 0

local _Center = CFrame_new()
local autoshiftvers = _Tune.AutoShiftVers

local weightB = car.Body["#Weight"]
local driveSeat = car.DriveSeat

--[[Initialize Client]]
local FWheelCount = 0
local RWheelCount = 0
local wDia = 0
local carWheels = car.Wheels
local carWheelChildren = carWheels:GetChildren()
local Wheels = {}
for i = 1, #carWheelChildren do
	local v = carWheelChildren[i]
	local name = v.Name
	if not v:IsA("BasePart") or not ValidWheelNames[name] then continue end
	local size = v.Size

	local base = v:FindFirstChild("Base")
	local arm = v:FindFirstChild("Arm")

	local steer = arm and arm:FindFirstChild("Steer") or nil
	local steerAttach0 = _Tune.PowerSteeringType == "New" and steer and steer.Attachment0 or nil

	local av = v:FindFirstChild("#AV")
	local bv = v:FindFirstChild("#BV")

	FWheelCount += FrontWheelNames[name] and 1 or 0
	RWheelCount += RearWheelNames[name] and 1 or 0

	local isFront = FrontWheelNames[name]
	local driven = ((_Tune.Config == "FWD" or _Tune.Config == "AWD") and isFront) or ((_Tune.Config == "RWD" or _Tune.Config == "AWD") and not isFront)

	local WheelSpeedValue = Instance_new("NumberValue", valueCache.WheelSpeedsFolder)
	WheelSpeedValue.Name = name
	local TCSTrackerValue = Instance_new("NumberValue", valueCache.TCSTrackerFolder)
	TCSTrackerValue.Name = name
	local ABSTrackerValue = Instance_new("NumberValue", valueCache.ABSTrackerFolder)
	ABSTrackerValue.Name = name
	local ESCTrackerValue = Instance_new("NumberValue", valueCache.ESCTrackerFolder)
	ESCTrackerValue.Name = name

	local data = {}
	data.Name = name
	data.OppositeWheel = nil
	data.SizeY = size.Y
	data.SizeY2 = size.Y*0.5
	data.Base = base
	data.Arm = arm
	data.Steer = steer
	data.SteerAttach0 = steerAttach0
	data.AV = av
	data.BV = bv
	data.isFront = isFront
	data.isLeft = LeftWheelNames[name]
	data.driven = driven
	data.WheelSpeedValue = WheelSpeedValue
	data.TCSTrackerValue = TCSTrackerValue
	data.ABSTrackerValue = ABSTrackerValue
	data.ESCTrackerValue = ESCTrackerValue
	data.RotVelocityMagnitude = 0
	data.WheelVelocityMagnitude = 0
	data.CanSteer = 0
	if driven then
		if data.SizeY > wDia then 
			wDia = data.SizeY 
		end
		Drive[#Drive + 1] = v
	end

	v:GetPropertyChangedSignal("Size"):Connect(function()
		Wheels[v].SizeY = v.Size.Y
		Wheels[v].SizeY2 = v.Size.Y*0.5
	end)

	Wheels[v] = data

	-- Check if can steer
	if arm and steer then
		data.CanSteer = 1
		if not v:GetAttribute("SteerDisabled") then
			data.CanSteer = 2
		end
	end
end--vanilla01 edit

for wheel, data in Wheels do
	data.OppositeWheel = Wheels[carWheels[OppositeNames[data.Name]]]
end

--[[Shutdown]]
driveSeat.ChildRemoved:Connect(function(child) 
	if child.Name=="SeatWeld" and child:IsA("Weld") then
		--Remove Flip Force
		if driveSeat:FindFirstChild("Flip") then
			if _Tune.FlipType == "New" then
				driveSeat.Flip.Enabled = false
			else
				driveSeat.Flip.MaxTorque = ZERO_VECTOR
			end
		end

		-- Save PBrake state
		tuneLocation["A-Chassis Interface"].Values.PBrake.Value = _PBrake

		--Remove Wheel Force
		for _, data in Wheels do
			if data.AV then
				data.AV.MotorMaxTorque = 0
				data.AV.AngularVelocity = 0
			end
			if data.BV then
				if ParkingGearEnabled then
					_CGear = -2
				else
					_PBrake = true
				end
				if data.isFront then
					data.BV.MotorMaxTorque = _Tune.ExitBrake and PBrakeForceF or 0
				else
					data.BV.MotorMaxTorque = _Tune.ExitBrake and PBrakeForceR or 0
				end
			end
		end

		-- Reintroduce touch controls
		if _Tune.Mobile then
			GuiService.TouchControlsEnabled = true
		end

		-- Tell server to remove
		tuneLocation.Shutdown:FireServer()
	end
end)

--[[Controls]]
local _CTRL = _Tune.Controls
local Controls = Instance_new("Folder",script.Parent)
Controls.Name = "Controls"
for i,v in _CTRL do
	local a=Instance_new("StringValue",Controls)
	a.Name=i
	a.Value=v.Name
	a.Changed:Connect(function()
		if i=="MouseThrottle" or i=="MouseBrake" then
			if a.Value == "MouseButton1" or a.Value == "MouseButton2" then
				_CTRL[i]=Enum.UserInputType[a.Value]
			else
				_CTRL[i]=Enum.KeyCode[a.Value]
			end
		else
			_CTRL[i]=Enum.KeyCode[a.Value]
		end
	end)
end

--Deadzone Adjust
local _PPH = _Tune.Peripherals
for i,v in _PPH do
	local a = Instance_new("IntValue",Controls)
	a.Name = i
	a.Value = v
	a.Changed:Connect(function() 
		a.Value = a.Value > 100 and 100 or (a.Value < 0 and 0 or a.Value)
		_PPH[i] = a.Value
	end)
end

--Input Handler
local function DealWithInput(input,IsRobloxFunction)
	if not UserInputService:GetFocusedTextBox() and not StarterGui:GetCore("DevConsoleVisible") and not (ChatWindowConfiguration and ChatWindowConfiguration.IsFocused) and not _InControls then --Ignore when UI Focus
		local KeyCode, UserInputState, UserInputType = input.KeyCode, input.UserInputState, input.UserInputType
		--Shift Down [Manual Transmission]
		if (KeyCode ==_CTRL.ContlrShiftDown or (_MSteer and KeyCode==_CTRL.MouseShiftDown) or ((not _MSteer) and KeyCode==_CTRL.ShiftDown)) and ((_IsOn and ((_TMode=="Auto" and _CGear<=1) and _Tune.AutoShiftVers == "New") or _TMode=="Semi") or _TMode=="Manual") and UserInputState == BEGIN_STATE then
			if not _ShiftDn then _ShiftDn = true end

			--Shift Up [Manual Transmission]
		elseif (KeyCode ==_CTRL.ContlrShiftUp or (_MSteer and KeyCode==_CTRL.MouseShiftUp) or ((not _MSteer) and KeyCode==_CTRL.ShiftUp)) and ((_IsOn and ((_TMode=="Auto" and _CGear<1) and _Tune.AutoShiftVers == "New") or _TMode=="Semi") or _TMode=="Manual") and UserInputState == BEGIN_STATE then
			if not _ShiftUp then _ShiftUp = true end

			--Toggle Clutch
		elseif (KeyCode ==_CTRL.ContlrClutch or (_MSteer and KeyCode==_CTRL.MouseClutch) or ((not _MSteer) and KeyCode==_CTRL.Clutch)) and _TMode=="Manual" then
			if UserInputState == BEGIN_STATE then
				_ClPressing = true
				_PlayerClutch = true
			elseif UserInputState == END_STATE then
				_ClPressing = false
				_PlayerClutch = false
			end

			--Toggle PBrake
		elseif KeyCode ==_CTRL.ContlrPBrake or (_MSteer and KeyCode==_CTRL.MousePBrake) or ((not _MSteer) and KeyCode==_CTRL.PBrake) or ((not _MSteer) and KeyCode==_CTRL.PBrake2) then
			if UserInputState == BEGIN_STATE then
				_PBrake = not _PBrake
			elseif UserInputState == END_STATE then
				if _VelocityMagnitude>5 then _PBrake = false end
			end

			--Toggle Transmission Mode
		elseif (KeyCode == _CTRL.ContlrToggleTMode or KeyCode == _CTRL.ToggleTransMode) and UserInputState == BEGIN_STATE then
			_TMode = _NextTransMode[_TMode]

			--Throttle
		elseif ((not _MSteer) and (KeyCode==_CTRL.Throttle or KeyCode == _CTRL.Throttle2)) or ((((_CTRL.MouseThrottle==MOUSE_1_TYPE or _CTRL.MouseThrottle==MOUSE_2_TYPE) and UserInputType == _CTRL.MouseThrottle) or KeyCode == _CTRL.MouseThrottle)and _MSteer) then
			if UserInputState == BEGIN_STATE then
				_IThrot = 1
			else
				_IThrot = 0
			end

			--Brake
		elseif ((not _MSteer) and (KeyCode==_CTRL.Brake or KeyCode == _CTRL.Brake2)) or ((((_CTRL.MouseBrake==MOUSE_1_TYPE or _CTRL.MouseBrake==MOUSE_2_TYPE) and UserInputType == _CTRL.MouseBrake) or KeyCode == _CTRL.MouseBrake)and _MSteer) then
			if UserInputState == BEGIN_STATE then
				_IBrake = 1
			else
				_IBrake = 0
			end

			--Steer Left
		elseif (not _MSteer) and (KeyCode==_CTRL.SteerLeft or KeyCode == _CTRL.SteerLeft2) then
			if UserInputState == BEGIN_STATE then
				_GSteerT = -1
				_SteerL = true
			else
				if _SteerR then
					_GSteerT = 1
				else
					_GSteerT = 0
				end
				_SteerL = false
			end

			--Steer Right
		elseif (not _MSteer) and (KeyCode==_CTRL.SteerRight or KeyCode == _CTRL.SteerRight2) then
			if UserInputState == BEGIN_STATE then
				_GSteerT = 1
				_SteerR = true
			else
				if _SteerL then
					_GSteerT = -1
				else
					_GSteerT = 0
				end
				_SteerR = false
			end

			--Toggle Mouse Controls
		elseif KeyCode ==_CTRL.ToggleMouseDrive then
			if UserInputState == END_STATE then
				_MSteer = not _MSteer
				_IThrot = 0
				_IBrake = 0
				_GSteerT = 0
			end

			--Toggle TCS and ESC
		elseif _Tune.TCSEnabled and _IsOn and (KeyCode == _CTRL.ToggleTCS or KeyCode == _CTRL.ContlrToggleTCS) then
			if UserInputState == END_STATE then 
				if _Tune.ESCEnabled then
					if _TCS and _ESC then
						_ESC = false
					elseif _TCS and not _ESC then
						_TCS = false
					elseif not _TCS and not _ESC then
						_TCS = true
						_ESC = true
					end
				else
					_TCS = not _TCS
				end
			end

			--Toggle ABS
		elseif _Tune.ABSEnabled and _IsOn and (KeyCode == _CTRL.ToggleABS or KeyCode == _CTRL.ContlrToggleABS) then
			if UserInputState == END_STATE then _ABS = not _ABS end

			--Toggle CS
		elseif _Tune.CSEnabled and _IsOn and (KeyCode == _CTRL.ToggleCS or KeyCode == _CTRL.ContlrToggleCS) then
			if UserInputState == END_STATE then _CS = not _CS end

		end

		--Variable Controls
		if UserInputType and GAMEPAD_TYPES[UserInputType] then
			--Gamepad Steering
			if KeyCode == _CTRL.ContlrSteer then
				local posX = input.Position.X
				if posX>= 0 then
					if math_abs(posX)>precalc.cDZone_R then
						_GSteerT = (posX-precalc.cDZone_R)*precalc.INV_CDZONE_R
					else
						_GSteerT = 0
					end
				else
					if math_abs(posX)>precalc.cDZone_L then
						_GSteerT = (posX+precalc.cDZone_L)*precalc.INV_CDZONE_L
					else
						_GSteerT = 0
					end
				end

				--Gamepad Throttle
			elseif KeyCode == _CTRL.ContlrThrottle then
				_IThrot = input.Position.Z < 0 and 0 or input.Position.Z

				--Gamepad Brake
			elseif KeyCode == _CTRL.ContlrBrake then
				_IBrake = input.Position.Z
			end
		end
	else
		_IThrot = 0
		_GSteerT = 0
		_IBrake = 0
	end
end

UserInputService.InputBegan:Connect(DealWithInput)
UserInputService.InputChanged:Connect(DealWithInput)
UserInputService.InputEnded:Connect(DealWithInput)
if VirtualInputEnabled then
	VirtualInput.Event:Connect(DealWithInput)
end

local function DealWithMobileInput()
	local guiButtons = script.Parent.Mobile.GUI

	guiButtons.Jump.InputBegan:Connect(function(input)
		if input.UserInputType ~= TOUCH_INPUT then return end
		player.Character:FindFirstChildWhichIsA("Humanoid").Jump = true
	end)

	local function touchTransmissionMode(Input)
		if Input.UserInputState == Enum.UserInputState.Begin then
			if not values:WaitForChild("TRANS_LOCK").Value then
				if _TMode == "Auto" then
					_Tune.AutoShiftVers = "New"
					_TMode = "Semi"
				else
					_Tune.AutoShiftVers = "Old"
					_TMode = "Auto"
				end
			end
		end
	end

	guiButtons.Centre.Transmission.InputBegan:Connect(touchTransmissionMode)


	--//Turn Left//--

	local function touchLeftTurn(Touch)
		if Touch.UserInputState == Enum.UserInputState.Begin then
			_GSteerT = -1
			_SteerL = true
		else
			if _SteerR then
				_GSteerT = 1
			else
				_GSteerT = 0
			end
			_SteerL = false
		end
	end
	guiButtons.Left.InputBegan:Connect(touchLeftTurn)
	guiButtons.Left.InputEnded:Connect(touchLeftTurn)

	--//Turn Right//--

	local function touchRightTurn(Touch)
		if Touch.UserInputState == Enum.UserInputState.Begin then
			_GSteerT = 1
			_SteerR = true
		else
			if _SteerL then
				_GSteerT = -1
			else
				_GSteerT = 0
			end
			_SteerR = false
		end
	end
	guiButtons.Right.InputBegan:Connect(touchRightTurn)
	guiButtons.Right.InputEnded:Connect(touchRightTurn)

	--//Half Brake//--

	local function touchHalfBrake(input)
		if input.UserInputState == Enum.UserInputState.Begin then
			_IBrake = 0.5
		else
			_IBrake = 0
		end
	end
	guiButtons.HalfBrake.InputBegan:Connect(touchHalfBrake)
	guiButtons.HalfBrake.InputEnded:Connect(touchHalfBrake)

	--//Full Brake//--

	local function touchBrake(input)
		if input.UserInputState == Enum.UserInputState.Begin then
			_IBrake = 0.5
		else
			_IBrake = 0
		end
	end
	guiButtons.FullBrake.InputBegan:Connect(touchBrake)
	guiButtons.FullBrake.InputEnded:Connect(touchBrake)

	--//Half Throttle//--

	local function touchHalfThrottle(input)
		if input.UserInputState == Enum.UserInputState.Begin and _IsOn then
			_IThrot = .5
		else
			_IThrot = 0
		end
	end
	guiButtons.HalfThrottle.InputBegan:Connect(touchHalfThrottle)
	guiButtons.HalfThrottle.InputEnded:Connect(touchHalfThrottle)

	--//Full Throttle//--

	local function touchThrottle(input)
		if input.UserInputState == Enum.UserInputState.Begin and _IsOn then
			_IThrot = 1
		else
			_IThrot = 0
		end
	end
	guiButtons.FullThrottle.InputBegan:Connect(touchThrottle)
	guiButtons.FullThrottle.InputEnded:Connect(touchThrottle)

	--//Shift Up//--

	local function touchShiftUp(Input)
		if Input.UserInputState == Enum.UserInputState.Begin then
			if not _ShiftUp then _ShiftUp = true end
		end
	end
	guiButtons.ShiftUp.InputBegan:Connect(touchShiftUp)

	--//Shift Down//--

	local function touchShiftDown(Input)
		if Input.UserInputState == Enum.UserInputState.Begin then
			if not _ShiftDn then _ShiftDn = true end
		end
	end
	guiButtons.ShiftDown.InputBegan:Connect(touchShiftDown)

	--//Handbrake//--

	local function touchHandbrake(input)
		if input.UserInputState == Enum.UserInputState.Begin then
			_PBrake = not _PBrake
		elseif input.UserInputState == Enum.UserInputState.End then
			if vector_magnitude(car.DriveSeat.AssemblyLinearVelocity)>5 then _PBrake = false
			end
		end
	end
	guiButtons.Handbrake.InputBegan:Connect(touchHandbrake)
	guiButtons.Handbrake.InputEnded:Connect(touchHandbrake)

	--//ABS//--

	local function touchABS (Touch)
		if Touch.UserInputState == Enum.UserInputState.Begin then
			_ABS = not _ABS
		end
	end
	guiButtons.Centre.ABSToggle.InputBegan:Connect(touchABS)
	guiButtons.Centre.ABSToggle.InputEnded:Connect(touchABS)
	
	--//ESC//--

	local function touchESC (Touch)
		if Touch.UserInputState == Enum.UserInputState.Begin then
			_ESC = not _ESC
		end
	end
	guiButtons.Centre.ESCToggle.InputBegan:Connect(touchESC)
	guiButtons.Centre.ESCToggle.InputEnded:Connect(touchESC)

	--//TCS//--

	local function touchTCS (Touch)
		if Touch.UserInputState == Enum.UserInputState.Begin then
			_TCS = not _TCS
		end
	end
	guiButtons.Centre.TCSToggle.InputBegan:Connect(touchTCS)
	guiButtons.Centre.TCSToggle.InputEnded:Connect(touchTCS)

end
if _Tune.Mobile then
	DealWithMobileInput()
end

--[[Drivetrain Initialize]]

--[[Throttle and Brake Input Smoothing]]
local function Inputs(dt)
	local deltaTime = math_clamp(60 * dt, 0, 2)
	if _InThrot <= _IThrot then
		_InThrot = _InThrot+(_Tune.ThrotAccel*deltaTime) > _IThrot and _IThrot or _InThrot+(_Tune.ThrotAccel*deltaTime)
	else
		_InThrot = _InThrot-(_Tune.ThrotDecel*deltaTime) < _IThrot and _IThrot or _InThrot-(_Tune.ThrotDecel*deltaTime)
	end
	if _InBrake <= _IBrake then
		_InBrake = _InBrake+(_Tune.BrakeAccel*deltaTime) > _IBrake and _IBrake or _InBrake+(_Tune.BrakeAccel*deltaTime)
	else
		_InBrake = _InBrake-(_Tune.BrakeDecel*deltaTime) < _IBrake and _IBrake or _InBrake-(_Tune.BrakeDecel*deltaTime)
	end
end

--[[Steering]]
if _Tune.SteeringType == "Auto" or _Tune.SteeringType == nil then -- We already set it to _Tune.SteerInner and _Tune.SteerOuter in the beginning of the script, so this is just here for Auto 
	SteerOuter = (_Tune.LockToLock*180)/_Tune.SteerRatio
	SteerInner = math.min(SteerOuter-(SteerOuter*(1-_Tune.Ackerman)),SteerOuter*1.2)
end

local function Steering(dt: number)
	local deltaTime = dt * 60
	local controller = LastInputWasGamepad or (_Tune.MSteerUsesContlr and _MSteer or false)
	local velocity = _Velocity.Magnitude
	local speedKmh = velocity * (Units.Length_mm/1000) * 3.6  -- Convert to km/h

	-- Auto-centering parameters--ItzMe_Darlin
	local MinAutoCenterSpeed = 20    -- km/h (steering won't center below this speed)
	local MaxAutoCenterSpeed = 100   -- km/h (full centering force reached at this speed)

	-- Auto-center strength (0-1) based on speed--ItzMe_Darlin
	local autoCenterStrength = 0
	if speedKmh > MinAutoCenterSpeed then
		autoCenterStrength = math.min((speedKmh - MinAutoCenterSpeed) / 
			(MaxAutoCenterSpeed - MinAutoCenterSpeed), 1)
	end

	-- Steering speeds with controller/mouse adjustments
	local SteerSpeed = controller and (_Tune.ContlrSteerSpeed>0 and _Tune.ContlrSteerSpeed or _Tune.SteerSpeed) 
		or _Tune.SteerSpeed * (1-math.min(velocity/(Units.Velocity_mdivs/3.6)/_Tune.SteerSpeedDecay,1-(_Tune.MinSteerSpeed/100)))

	local ReturnSpeed = controller and (_Tune.ContlrReturnSpeed>0 and _Tune.ContlrReturnSpeed or _Tune.ReturnSpeed) 
		or _Tune.ReturnSpeed * (1-math.min(velocity/(Units.Velocity_mdivs/3.6)/_Tune.SteerSpeedDecay,1-(_Tune.MinSteerSpeed/100)))

	-- Mouse steering input
	if _MSteer then
		local msWidth = math.max(1,mouse.ViewSizeX*_Tune.Peripherals.MSteerWidth/200)
		local mdZone = _Tune.Peripherals.MSteerDZone/100
		local mST = ((mouse.X-mouse.ViewSizeX/2)/msWidth)
		_GSteerT = math.abs(mST)<=mdZone and 0 or 
			(math.max(math.min((math.abs(mST)-mdZone),(1-mdZone)),0)/(1-mdZone))^_Tune.MSteerExp * (mST/math.abs(mST))
	end

	-- Counter-steer logic
	_CSAmt = (math.abs(_GSteerT) < _Tune.CSSteerThresh/100 and _CS and 
		velocity * (Units.Length_mm/1000) * 3.6 > _Tune.CSSpeedThresh) and
		(_Center:VectorToObjectSpace(_Velocity):Dot(Vector3.new(1,0,0))/
			math.max(velocity * (Units.Length_mm/1000) * 3.6, _Tune.CSSpeedThresh)) * (_Tune.CSAmt/100) or 0

	_CSActive = math.abs(_CSAmt) > (_Tune.CSAmt/100) * 0.01
	local SteerWithCounter = math.clamp(_GSteerT+_CSAmt, -1, 1)

	-- Steering interpolation with speed-based auto-centering
	if math.abs(SteerWithCounter) > 0.01 then
		if _GSteerC < SteerWithCounter then
			_GSteerC = math.min(SteerWithCounter, _GSteerC + (SteerSpeed * deltaTime))
		else
			_GSteerC = math.max(SteerWithCounter, _GSteerC - (SteerSpeed * deltaTime))
		end
	else
		-- Speed-based auto-centering--ItzMe_Darlin
		if autoCenterStrength > 0 then
			local effectiveReturnSpeed = ReturnSpeed * autoCenterStrength
			if _GSteerC > 0 then
				_GSteerC = math.max(0, _GSteerC - (effectiveReturnSpeed * deltaTime))
			elseif _GSteerC < 0 then
				_GSteerC = math.min(0, _GSteerC + (effectiveReturnSpeed * deltaTime))
			end
		end
	end

	-- Steer Decay Multiplier
	local sDecay = (1-math.min(_Velocity.Magnitude/(Units.Velocity_mdivs/3.6)/(_Tune.SteerDecay/(Units.Velocity_mdivs/3.6)),1-(_Tune.MinSteer/100)))
	local rsDecay = (1-math.min(_Velocity.Magnitude/(Units.Velocity_mdivs/3.6)/(_Tune.RSteerDecay/(Units.Velocity_mdivs/3.6)),1-(_Tune.MinSteer/100)))

	-- Apply Steering
	for wheel, data in Wheels do
		if data.CanSteer == 0 then continue end

		local angle = 0
		local rsteerVariableAngle = 1
		if data.CanSteer == 2 then
			if data.Name == "FL" then
				angle = (_GSteerC<0 and SteerInner or SteerOuter)*sDecay
			elseif data.Name == "FR" then
				angle = (_GSteerC<0 and SteerOuter or SteerInner)*sDecay
			elseif data.Name == "F" then
				angle = SteerInner*sDecay
			elseif data.Name == "RL" then
				angle = (_GSteerC<0 and RSteerInner or RSteerOuter)*rsDecay
			elseif data.Name == "RR" then
				angle = (_GSteerC<0 and RSteerOuter or RSteerInner)*rsDecay
			elseif data.Name == "R" then
				angle = RSteerInner*rsDecay
			end
			if not data.isFront then	
				if _Tune.FWSteer == "Static" then
					rsteerVariableAngle = -math.max(0,1-(_Velocity.Magnitude/_Tune.RSteerSpeed))
				elseif _Tune.FWSteer == "Speed" then
					rsteerVariableAngle = math.min(1,(_Velocity.Magnitude/_Tune.RSteerSpeed))
				elseif _Tune.FWSteer == "Both" then
					rsteerVariableAngle = -math.max(-1,1-(_Velocity.Magnitude/_Tune.RSteerSpeed))
				end
			end
		end

		if _Tune.PowerSteeringType == "New" then
			data.SteerAttach0.Orientation = Vector3.new(0, data.CanSteer==1 and 0 or _GSteerC*angle*rsteerVariableAngle, 0)
		else
			data.Steer.CFrame = data.Base.CFrame * (data.CanSteer == 1 and CFrame.new(0,0,0) or (CFrame.Angles(0, -math.rad(_GSteerC*angle*rsteerVariableAngle), 0)))
		end
	end
end

--[[Engine]]
local fFD = _Tune.FinalDrive*_Tune.FDMult
local fFDr = fFD*30/math_pi
local cGrav = (_Tune.GravComp > 0 and _Tune.GravComp or workspace.Gravity)*_Tune.InclineComp/35
local wDRatio = wDia*math_pi/60
local cfWRot = CFrame_Angles(math_pi*0.5,-math_pi*0.5,0)
local cfYRot = CFrame_Angles(0,math_pi,0)

--Electric Only Setup
if not _Tune.Engine and _Tune.Electric then 
	_Tune.Redline = _Tune.E_Redline 
	_Tune.ShiftRPM = _Tune.E_Redline
	_Tune.Turbochargers = 0
	_Tune.Superchargers = 0
	_Tune.Clutch = false 
	_Tune.IdleRPM = 0 
	_Tune.IdleThrottle = 0
	_Tune.ClutchType = "Clutch"
	_Tune.AutoShiftType = "DCT"
end

--Powertrain
task.wait()

--Automatic Transmission
local function Auto()
	if _IsOn then
		if _Tune.AutoShiftVers == "Old" and (_CGear == 0 or (ParkingGearEnabled and _CGear == -2)) then _CGear = 1 _ClPressing = false end
		if _CGear >= 1 then
			if (_CGear==1 and _InBrake > 0 and _VelocityMagnitude < 5) and _Tune.AutoShiftVers == "Old" then
				_CGear = -1 _ClPressing = false
			elseif _VelocityMagnitude > 5 and _Tune.ClutchType ~= "CVT" then
				if _Tune.AutoShiftMode == "RPM" then
					local temp = maxSpin * _Tune.Ratios[_CGear+1+ParkingGearOffset] * fFDr
					if temp > precalc.Redline_100 then temp = precalc.Redline_100 end
					if temp < 0 then temp = 0 end
					if _RPM>precalc.UpShiftRPM then
						if not _ShiftUp and not _Shifting then _ShiftUp = true end
					elseif temp < precalc.DownShiftRPM and _CGear>1 then
						if not _ShiftDn and not _Shifting then _ShiftDn = true end 
					end
				else
					if _VelocityMagnitude > math_ceil(wDRatio*precalc.UpShiftRPM/_CurrentRatio/fFD) then
						if not _ShiftUp and not _Shifting then _ShiftUp = true end
					elseif _VelocityMagnitude < math_ceil(wDRatio*precalc.DownShiftRPM/_Tune.Ratios[_CGear+1+ParkingGearOffset]/fFD) and _CGear>1 then
						if not _ShiftDn and not _Shifting then _ShiftDn = true end
					end
				end
			end
		else
			if (_InThrot > 0 and _VelocityMagnitude < 5) and _Tune.AutoShiftVers == "Old" then
				_CGear = 1 _ClPressing = false
			end
		end
	end 
end

local function Gear()
	if _ShiftUp and not _Shifting then
		if _CGear >= #_Tune.Ratios - 2 - ParkingGearOffset then _ShiftUp = false; return end
		if _TMode ~= "Manual" and not _IsOn then _ShiftUp = false; return end
		if _TMode == "Manual" and not _ClPressing then _ShiftUp = false; return end

		local NextGear = _CGear + 3 + ParkingGearOffset
		if _TMode ~= "Manual" and _Tune.ClutchType ~= "CVT" then
			_Shifting = true
			if _CGear > 0 then
				if _Tune.AutoShiftType == "DCT" then
					task.wait(_Tune.ShiftUpTime)
				elseif _Tune.AutoShiftType == "Rev" then
					local temp = maxSpin * _Tune.Ratios[NextGear] * fFDr
					if temp > precalc.SUB_REDLINE_REVBOUNCE then temp = precalc.SUB_REDLINE_REVBOUNCE end
					if temp < _Tune.IdleRPM then temp = _Tune.IdleRPM end
					repeat task.wait() until _RPM <= temp or not _IsOn or _ShiftDn
				end
			end
		end

		_Shifting = false
		_ShiftUp = false
		_CGear += 1
		if (_TMode ~= "Manual" or (_TMode == "Manual" and not _PlayerClutch)) and _IsOn then _ClPressing = false end
	end

	if _ShiftDn and not _Shifting then
		if _CGear <= -1 - ParkingGearOffset then _ShiftDn = false; return end
		if _TMode ~= "Manual" and not _IsOn then _ShiftDn = false; return end
		if _TMode == "Manual" and not _ClPressing then _ShiftDn = false; return end

		local PrevGear = _CGear + 1 + ParkingGearOffset
		if _TMode ~= "Manual" then
			_Shifting = true
			if _CGear > 1 then
				if _Tune.AutoShiftType == "DCT" then
					task.wait(_Tune.ShiftDnTime)
				elseif _Tune.AutoShiftType == "Rev" then
					local temp = maxSpin * _Tune.Ratios[PrevGear] * fFDr
					if temp > precalc.SUB_REDLINE_REVBOUNCE then temp = precalc.SUB_REDLINE_REVBOUNCE end
					if temp < _Tune.IdleRPM then temp = _Tune.IdleRPM end
					repeat task.wait() until _RPM >= temp or not _IsOn or _ShiftUp
				end
			end
		end

		_Shifting = false
		_ShiftDn = false
		_CGear -= 1
		if (_TMode ~= "Manual" or (_TMode == "Manual" and not _PlayerClutch)) and _IsOn then _ClPressing = false end
	end
end

local _GoalRPM=0
local tqTCS = 1
local _StallOK = false
local ticc = tick()

--Power calculation prerequesites
local function f(m, n, p, q, M, b, x)
	return math_clamp(M - ((q - n)/(b^p - b^m) * (b^x - b^m) + n), 0, M)
end


local function Engine(dt)
	local deltaTime = math_clamp(60 * dt, 0, 2)

	local revThrot=_GThrot
	local _WheelRPM = driveWheelSpeed*_CurrentRatio*fFDr

	--CVT
	if _Tune.ClutchType == "CVT" then
		local ratio = (_Tune.CVTRPM*_GThrot)/(driveWheelSpeed*fFDr)
		if ratio < _Tune.CVTMinRatio then ratio = _Tune.CVTMinRatio elseif ratio > _Tune.CVTMaxRatio then ratio = _Tune.CVTMaxRatio end
		_CVTRatio = ratio
	end

	--Update ratio
	_CurrentRatio = _Tune.ClutchType == "CVT" and _CVTRatio or _Tune.Ratios[_CGear+2+ParkingGearOffset]
	_spLimit = _Tune.Redline/(fFDr*_CurrentRatio)
	if _CurrentRatio*fFDr == 0 then
		_spLimit = 0
	end -- Prevents [nan] from dividing by 0

	--Flywheel/clutch-dumping
	local fe = (_RPM - _WheelRPM) * _Tune.DumpMult
	if fe < 0 then fe = 0 end
	_FlywheelEnergy = fe * (1 - _Clutch) * 1.356 * Units.Torque_nm

	--Determine RPM
	local revMin = 0
	local goalMin = 0
	local goalMax = _Tune.Redline

	if _Shifting and _ShiftUp then 
		_GThrot = precalc.IdleThrottle_100
	elseif _Shifting and _ShiftDn then
		_GThrot = precalc.ShiftThrot_100
	else
		if (_Tune.AutoShiftVers == "Old" and _CGear==-1 and _TMode=="Auto") then
			_GThrot = _InBrake
		else
			_GThrot = _InThrot > precalc.IdleThrottle_100 and _InThrot or precalc.IdleThrottle_100
		end
	end

	if (_Tune.AutoShiftVers == "Old" and _CGear==-1 and _TMode=="Auto") then
		_GBrake = _InThrot
	else
		_GBrake = _InBrake
	end

	if not _IsOn then 
		ticc = tick()
		if _AutoClutch then
			_Clutch = 1 
		end
		_GThrot = 0
	end

	if ((_ClPressing and (_CGear == 0 or (ParkingGearEnabled and _CGear == -2))) or (_PlayerClutch and _CGear ~= 0)) and _Tune.NeutralLimit then
		if ((_CGear == 0 or (ParkingGearEnabled and _CGear == -2)) and not _Tune.LimitClutch) or _Tune.LimitClutch then
			goalMax = _Tune.NeutralRevRPM
		end
	end

	-- Rev limiter/speed limiter
	if _RPM >= _Tune.Redline then
		revLimiting = true
	elseif _RPM < goalMax-_Tune.RevBounce then
		revLimiting = false
	end
	if revLimiting then
		_GThrot = precalc.IdleThrottle_100
	end

	local limit = (_CGear<0 and _Tune.ReverseSpeed or _Tune.SpeedLimit)
	if limit > 0 then
		local tmp = (_VelocityMagnitude / (precalc.Velocity_mdivs_36) - (limit - _Tune.SLimitGradient)) / _Tune.SLimitGradient
		if tmp < 0 then tmp = 0 elseif tmp > 1 then tmp = 1 end
		tmp = 1 - tmp
		if tmp < precalc.IdleThrottle_100 then tmp = precalc.IdleThrottle_100 end
		if _GThrot > tmp then _GThrot = tmp end
		if _Tune.SLimitBrake then
			local tmp = (_VelocityMagnitude / (precalc.Velocity_mdivs_36) - limit) / _Tune.SLimitGradient
			if tmp < 0 then tmp = 0 elseif tmp > 1 then tmp = 1 end
			if _GBrake < tmp then _GBrake = tmp end
		end
	end

	-- Idle
	if _RPM < _Tune.IdleRPM + (_Tune.IdlePadding or 0) and _IsOn then
		local v = (_Tune.IdleRPM + (_Tune.IdlePadding or 0) - _RPM) / (_Tune.IdleDamping or 400)
		if v < 0 then v = 0 elseif v > 1 then v = 1 end
		if _GThrot < v then _GThrot = v end
	end


	if (_Tune.Engine or _Tune.Electric) and (not _Starting) then
		local limiter = _RPM - (_Tune.RevDecay * deltaTime) + (_Tune.RevAccel * revThrot * deltaTime)
		local inner = _RPM - _Tune.IdleRPM
		if inner < 0 then inner = 0 end
		local denom = _Tune.Redline - _Tune.IdleRPM
		if denom < 1 then denom = 1 end
		local frac = inner / denom
		if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
		limiter = limiter - (frac * _Tune.RevDecayRPM * deltaTime)
		if limiter < goalMin then limiter = goalMin elseif limiter > goalMax then limiter = goalMax end
		_GoalRPM = limiter
	end


	--Starting
	if _Starting then
		local val = _GoalRPM + _Tune.IgnitionAccel * deltaTime
		local maxVal = _Tune.IgnitionRPM
		if _WheelRPM > maxVal then maxVal = _WheelRPM end
		if val < 0 then val = 0 elseif val > maxVal then val = maxVal end
		_GoalRPM = val
		IsOnValue.Value = _GoalRPM > _Tune.IgnitionMinRPM
	end


	--Set RPM
	local temp = (_GoalRPM*(1-deltaTime) + _WheelRPM*deltaTime)*(1-_Clutch) + _GoalRPM*_Clutch
	local aRPM = (temp < revMin and revMin or temp)
	local clutchP_temp = math_abs(aRPM-_RPM) / (_Tune.Flywheel*deltaTime)
	local clutchP = clutchP_temp > 0.9 and 0.9 or clutchP_temp
	if _ClPressing then clutchP = 0 end
	_RPM = aRPM*(1-clutchP) + _RPM*clutchP

	if _Tune.OverRev == false and _RPM > _Tune.Redline then _RPM = _Tune.Redline end

	if _RPM<=(_Tune.IdleRPM/4) and _StallOK and (tick()-ticc>=0.2) and _Tune.Stall then IsOnValue.Value = false end
	local rpm_invRedline = (_RPM*precalc.INV_REDLINE)

	--Clutch
	if _Shifting or (_CGear == 0 or (ParkingGearEnabled and _CGear == -2)) then
		_ClPressing = true
		_Clutch = 1
		_StallOK = false
	end

	if _Tune.Clutch then
		if not _AutoClutch then -- Purely manual clutch (when AutoClutch is disabled in menu)
			_Clutch = _ClPressing and 1 or 0
		else -- Auto Clutch Logic for Auto/Semi/Manual
			if _TMode == "Manual" then -- In Manual mode, clutch is always direct player input
				_Clutch = _ClPressing and 1 or 0
			else -- Auto/Semi modes use modulation
				if _Tune.ClutchType == "Clutch" or _Tune.ClutchType == "CVT" then
					if _ClPressing then _ClutchKick = 1 end
					_ClutchKick = _ClutchKick*(precalc.ClutchEngage_100)
					local ClRPMInfluence = _RPM*_Tune.ClutchRPMMult*precalc.INV_REDLINE < 0 and 0 or _RPM*_Tune.ClutchRPMMult*precalc.INV_REDLINE
					if _Tune.ClutchMode == "New" then ClRPMInfluence = 0 end
					_ClutchModulate = ((((_VelocityMagnitude/precalc.Velocity_mdivs_36/_Tune.SpeedEngage)/math_abs(_CGear)) + ClRPMInfluence) - _ClutchKick) > 1 and 1 or ((((_VelocityMagnitude/precalc.Velocity_mdivs_36/_Tune.SpeedEngage)/math_abs(_CGear)) + ClRPMInfluence) - _ClutchKick)
				elseif _Tune.ClutchType == "TorqueConverter" and _Tune.TQLock then
					if (_GThrot<=precalc.IdleThrottle_100 and _VelocityMagnitude*precalc.INV_Velocity_mdivs_36<_Tune.SpeedEngage) or (_GThrot>precalc.IdleThrottle_100 and (_RPM < _Tune.RPMEngage and _WheelRPM < _Tune.RPMEngage)) then
						_ClutchModulate = _ClutchModulate*(precalc.ClutchEngage_100) > 1 and 1 or _ClutchModulate*(precalc.ClutchEngage_100)
					else
						_ClutchModulate = (_ClutchModulate*(precalc.ClutchEngage_100)+precalc.ClutchEngageFactor) > 1 and 1 or (_ClutchModulate*(precalc.ClutchEngage_100)+precalc.ClutchEngageFactor)
					end
				elseif _Tune.ClutchType == "TorqueConverter" and not _Tune.TQLock then
					_ClutchModulate = rpm_invRedline*0.7 > 1 and 1 or rpm_invRedline*0.7
				end
				if not _ClPressing then _Clutch = (1-_ClutchModulate) > 1 and 1 or (1-_ClutchModulate) else _Clutch = 1 end
			end
		end

		_StallOK = (_Clutch<=0.01) or _StallOK
	else
		_StallOK = false
		if not _ClPressing and not _Shifting then _Clutch = 0 else _Clutch = 1 end
	end

	-- Things that apply the clutch
	if _AutoClutch and (_Starting or (_Tune.RemoveCreep and _TMode ~= "Manual" and _RPM < _Tune.IdleRPM+(_Tune.IdlePadding or 0) and _IThrot < .1) or (revLimiting and _Tune.OverRev == false)) then
		_Clutch = 1
	end

	-- Torque calculations (Detomiks)
	-- What you see here is mostly just ported over from Desmos.
	if (not engine) or _Tune.CustomEngineCalculations == false then
		local x = _RPM * 0.001
		local NTorque = 0
		local ETorque = 0
		local TTorque = 0
		local STorque = 0
		if _Tune.Engine then
			local NIdleTorque = f(precalc.IdleRPM_1000, _Tune.IdleTorque, precalc.PeakTorqueRPM_1000, _Tune.PeakTorque, _Tune.PeakTorque, _Tune.IdleTorqueCurve, x)
			local NRedlineTorque = f(precalc.PeakTorqueRPM_1000, _Tune.PeakTorque, precalc.Redline_1000, _Tune.RedlineTorque, _Tune.PeakTorque, precalc.InvRedlineTorqueCurve, x)
			local VVL = _Tune.VVLTorque and _Tune.VVLTorque > 0 and _Tune.VVLTorque - f(precalc.VVLRPM_1000, 0, (_Tune.VVLRPM + _Tune.VVLTime)*0.001, _Tune.VVLTorque, _Tune.VVLTorque, _Tune.VVLCurve, x) or 0
			local AirPressurePercent = math_exp(precalc.GAS_CONST * (_Center.Y * Units.Length_mm * 0.001) / (GlobalTemperature + 273.15)) -- look up the barometric formula 
			NTorque = (_Tune.Engine and 1 or 0) * (_Tune.PeakTorque - NIdleTorque - NRedlineTorque + VVL) * AirPressurePercent
			_NH, _NT = (NTorque*x)*precalc.INV_5_252, NTorque

			if _Tune.Turbochargers > 0 then
				local _TBoostGoal = _Tune.Turbochargers * ((_GThrot^3) * precalc.TSIZE_100 * ((NTorque*x)*precalc.INV_5_252) - f(precalc.IdleRPM_1000, _Tune.T_IdleBoost, precalc.TPeakRPM_1000, _Tune.T_Boost, (_GThrot^3) * precalc.TSIZE_100 * ((NTorque*x)*precalc.INV_5_252), precalc.InvTCurve, x))
				if _TBoostGoal > _TBoost then
					_TBoost = _TBoost + math_min(_Tune.T_SpoolIncrease*(_TBoostGoal-_TBoost), _Tune.T_SpoolIncrease * precalc.TSIZE_10 * _Tune.Turbochargers) * deltaTime -- i should probably base this off of the maximum horsepower instead of the RPM, but it's the same thing anyway
				elseif _TBoost > _TBoostGoal then
					_TBoost = _TBoost + _Tune.T_SpoolDecrease*(_TBoostGoal-_TBoost) * deltaTime
				end
				_TBoost = math_clamp(_TBoost, 0, _Tune.Turbochargers * _Tune.T_Boost)

				TTorque = _TBoost * _Tune.T_Efficiency
				_TH, _TT = (TTorque*x)*precalc.INV_5_252, TTorque
			end
			if _Tune.Superchargers > 0 then
				local SIdleBoost = f(precalc.IdleRPM_1000, _Tune.S_IdleBoost, precalc.SPeakRPM_1000, _Tune.S_Boost, _Tune.S_Boost, _Tune.S_IdleCurve, x)
				local SRedlineBoost = f(precalc.SPeakRPM_1000, _Tune.S_Boost, precalc.Redline_1000, _Tune.S_RedlineBoost, _Tune.S_Boost, precalc.InvSRedlineCurve, x)
				local _SBoostGoal = _Tune.Superchargers * _GThrot * (_Tune.S_Boost - SIdleBoost - SRedlineBoost)
				if _SBoostGoal > _SBoost then
					_SBoost = math_min(_SBoost + _Tune.S_Boost*_Tune.S_Response*deltaTime, _SBoostGoal)
				elseif _SBoost > _SBoostGoal then
					_SBoost = math_max(_SBoost - _Tune.S_Boost*_Tune.S_Response*deltaTime, _SBoostGoal)
				end
				STorque = _SBoost * _Tune.S_Efficiency
				_SH, _ST = (STorque*x)*precalc.INV_5_252, STorque
			end
			if _Tune.Turbochargers > 0 or _Tune.Superchargers > 0 then
				_BH, _BT = ((TTorque+STorque)*x)*precalc.INV_5_252, TTorque+STorque
			end
		end
		if _Tune.Electric then
			ETorque = (_Tune.Electric and 1 or 0) * (_Tune.E_Torque - f(precalc.ETransitionRPM_1000, _Tune.E_Torque, precalc.ERedline_1000, _Tune.E_RedlineTorque, _Tune.E_Torque, _Tune.E_Curve, x))
			_EH, _ET = (ETorque*x)*precalc.INV_5_252, ETorque
		end
		local TotalTorque = math_clamp(NTorque + ETorque + TTorque + STorque, _Tune.Stall and 0 or _Tune.IdleTorque, precalc.HPLimit*(5.252/x))
		_HP, _TQ = (TotalTorque*x)*precalc.INV_5_252, TotalTorque
	else
		engine.run({
			-- Manually add environment variables here
			_RPM = _RPM,
			_GThrot = _GThrot,
			_IsOn = _IsOn,
			_CGear = _CGear,

		}, dt)

		_Boost = engine._Boost
		_TBoost = engine._TBoost
		_SBoost = engine._SBoost

		_HP = engine._HP
		_TQ = engine._TQ
		_NH = engine._NH
		_NT = engine._NT
		_EH = engine._EH
		_ET = engine._ET
		_TH = engine._TH
		_TT = engine._TT
		_SH = engine._SH
		_ST = engine._ST
		_BH = engine._BH
		_BT = engine._BT
	end

	-- Exit engine
	_OutTorque = _TQ * _CurrentRatio * fFD
	local iComp = (_Center.LookVector.Y)*cGrav*math_sign(_CGear)
	_OutTorque = _OutTorque*math_max(1,(1+iComp))

	--Update Wheels
	for wheel, data in Wheels do
		local wheelPosition = wheel.Position
		--Apply Power
		local on=1
		if not _IsOn then on=0 end
		local throt = _GThrot
		local brake = _GBrake
		local clutch=1
		if _ClPressing or (_AutoClutch and (_Starting or (_Tune.RemoveCreep and _RPM < _Tune.IdleRPM+(_Tune.IdlePadding or 0) and _IThrot < .1))) then clutch=0 end --for some reason, the car still creeps forward when starting the car if i don't do this
		local tq = _OutTorque

		--Apply ESC
		local tqESC = 0
		if not (data.Name == F or data.Name == R) and _ESC and (_VelocityMagnitude*precalc.INV_Velocity_mdivs_36) > _Tune.ESCSpeed then
			local g = weightB.CFrame:VectorToObjectSpace(_Acceleration/(Units.Velocity_mdivs)/((_Tune.GravComp>0 and _Tune.GravComp or workspace.Gravity)*precalc.LENGTH_MM_1000))
			if math_sign(_GSteerC) ~= math_sign(g.X) then
				local centerVelZ = _Center:VectorToObjectSpace(_Velocity).Z
				local diff = _GSteerC-(g.X*-math_sign(_Center:VectorToObjectSpace(_Velocity).Z))
				if math_abs(diff) > _Tune.ESCThreshold then
					local escVector, escBias = 1, (_Tune.ESCVector+1)
					if data.isFront then escVector = escVector*(2-escBias)
					else escVector = escVector*escBias end
					tqESC = (data.isLeft and 1 or -1) * math_sign(diff)*escVector
					throt += (math_max(tqESC,0) - throt) * precalc.ESCThrottle_100
					brake += (-math_min(tqESC,0) - brake) * precalc.ESCBrake_100
				end
			end
		end
		_ESCActive = tqESC ~= 0 or _ESCActive
		_ESCTracker[data.Name] = tqESC

		--Apply ABS
		local tqABS = 1
		if _ABS and brake > 0 then
			local slip = math_abs(data.RotVelocityMagnitude * (data.SizeY2) / precalc.Velocity_mdivs_36 - data.WheelVelocityMagnitude / precalc.Velocity_mdivs_36) - _Tune.ABSThreshold
			tqABS = 1 - (math_min(math_max(0, slip) / _Tune.ABSGradient, 1) * precalc.ABSLimitFactor)
		end
		_ABSActive = tqABS < 1 or _ABSActive
		_ABSTracker[data.Name] = 1 - tqABS

		local PBrakeV=0
		if _PBrake==true or _CGear == -2 then PBrakeV=1 else PBrakeV=0 end

		-- Apply Power
		if data.driven then
			--Differential/Torque-Vectoring
			local RRdiffMult=1
			local RLdiffMult=1
			local FRdiffMult=1
			local FLdiffMult=1

			if data.Name==FR then
				local avg=((data.RotVelocityMagnitude/data.OppositeWheel.RotVelocityMagnitude)-1)*precalc.FDIFF_PRELOAD_10
				local diffCalc = 1 - (precalc.FDIFF_POWER_100*avg*_GThrot + precalc.FDIFF_COAST_100*avg*(1-_GThrot))
				diffCalc = math_clamp(diffCalc, 0, 2)
				FRdiffMult = math_ceil(diffCalc*100)*0.01
				FLdiffMult = 2 - FRdiffMult
			elseif data.Name==FL then
				local avg = ((data.RotVelocityMagnitude/data.OppositeWheel.RotVelocityMagnitude)-1)*precalc.FDIFF_PRELOAD_10
				local diffCalc = 1 - (precalc.FDIFF_POWER_100*avg*_GThrot + precalc.FDIFF_COAST_100*avg*(1-_GThrot))
				diffCalc = math_clamp(diffCalc, 0, 2)
				FLdiffMult = math_ceil(diffCalc*100)*0.01
				FRdiffMult = 2 - FLdiffMult
			elseif data.Name==RR then
				local avg = ((data.RotVelocityMagnitude/data.OppositeWheel.RotVelocityMagnitude)-1)*precalc.RDIFF_PRELOAD_10
				local diffCalc = 1 - (precalc.RDIFF_POWER_100*avg*_GThrot + precalc.RDIFF_COAST_100*avg*(1-_GThrot))
				diffCalc = math_clamp(diffCalc, 0, 2)
				RRdiffMult = math_ceil(diffCalc*100)*0.01
				RLdiffMult = 2 - RRdiffMult
			elseif data.Name==RL then
				local avg = ((data.RotVelocityMagnitude/data.OppositeWheel.RotVelocityMagnitude)-1)*precalc.RDIFF_PRELOAD_10
				local diffCalc = 1 - (precalc.RDIFF_POWER_100*avg*_GThrot + precalc.RDIFF_COAST_100*avg*(1-_GThrot))
				diffCalc = math_clamp(diffCalc, 0, 2)
				RLdiffMult = math_ceil(diffCalc*100)*0.01
				RRdiffMult = 2 - RLdiffMult
			end

			--Apply torque split
			-- This takes the total amount of torque alotted to the front or rear wheels, then divides it by how many wheels there are
			local bias = (_Tune.Config == "AWD" and (_TorqueVector+1)*0.5) or (_Tune.Config == "FWD" and 0) or 1
			tq = data.isFront and (tq * (1 - bias)) / FWheelCount or (tq * bias) / RWheelCount

			--Apply TCS
			tqTCS = 1
			if _TCS and throt > precalc.IdleThrottle_100 then
				local slip = math_abs(data.RotVelocityMagnitude * (data.SizeY2) / precalc.Velocity_mdivs_36 - data.WheelVelocityMagnitude / precalc.Velocity_mdivs_36) - _Tune.TCSThreshold
				tqTCS = 1 - (math_min(math_max(0, slip) / _Tune.TCSGradient, 1) * precalc.TCSLimitFactor)
			end
			_TCSActive = tqTCS < 1 or _TCSActive
			_TCSTracker[data.Name] = 1-tqTCS

			--Update Forces
			local tqOUT = (tq*1.356*Units.Torque_nm*throt*tqTCS*on*clutch) + (_FlywheelEnergy/#Drive)
			-- convert lb-ft to nm to roblox stuff
			-- if it reaches an absurdly high number, set it to 0 to try and prevent physics death

			if data.Name==RR then
				data.AV.MotorMaxTorque=tqOUT*RRdiffMult
			elseif data.Name==RL then
				data.AV.MotorMaxTorque=tqOUT*RLdiffMult
			elseif data.Name==FR then
				data.AV.MotorMaxTorque=tqOUT*FRdiffMult
			elseif data.Name==FL then
				data.AV.MotorMaxTorque=tqOUT*FLdiffMult
			else
				data.AV.MotorMaxTorque=tqOUT
			end
			data.AV.AngularVelocity = _spLimit * math_sign(_CGear)
			if data.isFront then
				data.BV.MotorMaxTorque = (FBrakeForce*brake*tqABS) + (EBrakeForce*clutch*((1-throt)*rpm_invRedline)) + (PBrakeForceF*PBrakeV)
			else
				data.BV.MotorMaxTorque = (RBrakeForce*brake*tqABS) + (EBrakeForce*clutch*((1-throt)*rpm_invRedline)) + (PBrakeForceR*PBrakeV)
			end
		else--luaint edit
			data.AV.MotorMaxTorque=0
			data.AV.AngularVelocity=0
			if data.isFront then
				data.BV.MotorMaxTorque = (FBrakeForce*brake*tqABS) + (PBrakeForceF*PBrakeV)
			else
				data.BV.MotorMaxTorque = (RBrakeForce*brake*tqABS) + (PBrakeForceR*PBrakeV)
			end
		end
	end
end

-- Wheel output values
local function GetCenter()
	local centerF = ZERO_VECTOR
	local centerR = ZERO_VECTOR
	local countF = 0
	local countR = 0
	for wheel, data in Wheels do
		if data.isFront then
			centerF += wheel.Position
			countF += 1
		else
			centerR += wheel.Position
			countR += 1
		end
	end
	centerF /= countF
	centerR /= countR

	return CFrame_lookAt(centerR:Lerp(centerF,.5),centerF)
end

local function WheelOutput(dt)
	_TCSAmt = 0
	_ABSAmt = 0
	_ESCAmt = 0
	local tcsCount = 0
	local absCount = 0
	local escCount = 0
	local rot = 0
	local count = 0
	local driveCount = 0
	maxSpin = 0
	driveWheelSpeed = 0
	for wheel, data in Wheels do
		count += 1
		-- Wheel speeds
		if not _WheelSpeedsTable[data.Name] then
			_WheelSpeedsTable[data.Name] = {}
		end
		data.RotVelocityMagnitude = vector_magnitude(wheel.RotVelocity)
		data.WheelVelocityMagnitude = vector_magnitude(wheel.AssemblyLinearVelocity)
		table_insert(_WheelSpeedsTable[data.Name], data.RotVelocityMagnitude)
		if #_WheelSpeedsTable[data.Name] > 8 then
			table_remove(_WheelSpeedsTable[data.Name], 1)
		end
		local avg = 0
		local avgCount = 0
		for _, a in _WheelSpeedsTable[data.Name] do
			avg += a
			avgCount += 1
		end
		avg = avg / avgCount
		_WheelSpeeds[data.Name] = avg
		if data.driven then
			driveWheelSpeed += avg
			driveCount += 1
			if avg > maxSpin then
				maxSpin = avg
			end
		end

		-- Output wheel speeds
		data.WheelSpeedValue.Value = _WheelSpeeds[data.Name] -- I'm not using the avg variable here for future-proofing if we change the calculation later and stuff
		rot += _WheelSpeeds[data.Name]*(data.SizeY2)

		-- TCS
		if _TCSTracker[data.Name] then
			data.TCSTrackerValue.Value = _TCSTracker[data.Name]
			_TCSAmt += _TCSTracker[data.Name]
			tcsCount += 1
		end

		-- ABS
		if _ABSTracker[data.Name] then
			data.ABSTrackerValue.Value = _ABSTracker[data.Name]
			_ABSAmt += _ABSTracker[data.Name]
			absCount += 1
		end

		-- ESC
		if _ESCTracker[data.Name] then
			data.ESCTrackerValue.Value = _ESCTracker[data.Name]
			_ESCAmt += math_abs(_ESCTracker[data.Name])
			escCount += 1
		end
	end
	driveWheelSpeed = driveWheelSpeed / driveCount

	-- Wheel speeds
	_AvgWheelSpeed = rot / count
	-- TCS
	_TCSAmt = _TCSAmt / tcsCount
	_TCSActive = false
	-- ABS
	_ABSAmt = _ABSAmt / absCount
	_ABSActive = false
	-- ESC
	_ESCAmt = _ESCAmt / escCount
	_ESCActive = false
end

--[[Flip]]
local function Flip()
	--Detect Orientation
	if (driveSeat.CFrame*precalc.PI_2_ANGLE).LookVector.Y > .1 or FlipDB then
		FlipWait=tick()

		--Apply Flip
	else
		if tick()-FlipWait>=3 then
			FlipDB=true
			if _Tune.FlipType == "New" then
				local gyro = driveSeat.Flip
				gyro.Enabled = true
				task.wait(1)
				gyro.Enabled = false
			else
				local gyro = driveSeat.Flip
				gyro.MaxTorque = vector_create(10000,0,10000)
				gyro.P=3000
				gyro.D=500
				task.wait(1)
				gyro.MaxTorque = vector_create(0,0,0)
				gyro.P=0
				gyro.D=0
			end
			FlipDB=false
		end
	end
end

--[[Last Input Type]]
local function onLastInputTypeChanged(inputType)
	LastInputWasGamepad = GAMEPAD_TYPES[inputType]

	--Mobile
	LastInputWasMobile = inputType == TOUCH_INPUT
	if LastInputWasMobile then
		_Tune.AutoShiftVers = "Old"
		_TMode = "Auto"
	else
		_Tune.AutoShiftVers = autoshiftvers
	end
end

--[[Run]]
--In case of car death
driveSeat.AncestryChanged:Connect(function() 
	if driveSeat.Parent then return end 
	task.wait(10) 
	script.Parent:Destroy() 
end)

--Changes
onLastInputTypeChanged(UserInputService:GetLastInputType())
UserInputService.LastInputTypeChanged:Connect(onLastInputTypeChanged)

IsOnValue.Changed:Connect(function(value)
	_IsOn = value
end)

valueCache.ControlsOpenValue.Changed:Connect(function(value)
	_InControls = value
end)

StartingValue.Changed:Connect(function(value)
	_Starting = value
end)

valueCache.AutoClutchValue.Changed:Connect(function(value)
	_AutoClutch = value
end)

--Runtime Loops
local function RuntimeLoop(dt)
	--Set dt more than 0
	if dt <= 0 then dt = 1*0.001 end

	--Update Internal Values
	--Velocity
	_Center = GetCenter()
	_Velocity = weightB.AssemblyLinearVelocity
	_VelocityMagnitude  = vector_magnitude(_Velocity)
	if _Velocity-_OldVelocity ~= ZERO_VECTOR then
		_Acceleration = (_Velocity - _OldVelocity)*(1/dt)
	end
	_OldVelocity = _Velocity

	--Update External Values
	-- Transmission
	valueCache.ClutchValue.Value = _Clutch
	valueCache.GearValue.Value = _CGear
	valueCache.TransmissionModeValue.Value = _TMode
	valueCache.CurrentRatioValue.Value = _CurrentRatio
	valueCache.RPMValue.Value = _RPM
	-- Boost
	valueCache.BoostValue.Value = _TBoost + _SBoost
	valueCache.BoostTurboValue.Value = _TBoost
	valueCache.BoostSuperValue.Value = _SBoost
	-- Horsepower
	valueCache.HpNaturalValue.Value = _NH
	valueCache.HpElectricValue.Value = _EH
	valueCache.HpTurboValue.Value = _TH
	valueCache.HpSuperValue.Value = _SH
	valueCache.HpBoostedValue.Value = _BH
	valueCache.HorsepowerValue.Value = _HP
	-- Torque
	valueCache.TqNaturalValue.Value = _NT
	valueCache.TqElectricValue.Value = _ET
	valueCache.TqTurboValue.Value = _TT
	valueCache.TqSuperValue.Value = _ST
	valueCache.TqBoostedValue.Value = _BT
	valueCache.TorqueValue.Value = _TQ
	-- Inputs
	valueCache.ThrottleValue.Value = _GThrot
	valueCache.InputThrottleValue.Value = _IThrot
	valueCache.BrakeValue.Value = _GBrake
	valueCache.InputBrakeValue.Value = _IBrake
	valueCache.SteerCValue.Value = _GSteerC
	valueCache.SteerTValue.Value = _GSteerT
	valueCache.MouseSteerOnValue.Value = _MSteer
	valueCache.PBrakeValue.Value = _PBrake
	-- Velocity
	valueCache.VelocityValue.Value = _Velocity
	valueCache.AverageRotSpeedValue.Value = _AvgWheelSpeed
	valueCache.AccelerationValue.Value = _Acceleration
	-- Misc
	valueCache.CenterValue.Value = _Center
	valueCache.TCSValue.Value = _TCS
	valueCache.TCSActiveValue.Value = _TCSActive
	valueCache.TCSAmtValue.Value = _TCSAmt
	valueCache.ABSValue.Value = _ABS
	valueCache.ABSActiveValue.Value = _ABSActive
	valueCache.ABSAmtValue.Value = _ABSAmt
	valueCache.ESCValue.Value = _ESC
	valueCache.ESCActiveValue.Value = _ESCActive
	valueCache.ESCAmtValue.Value = _ESCAmt
	valueCache.CSValue.Value = _CS
	valueCache.CSActiveValue.Value = _CSActive
	valueCache.CSAmtValue.Value = _CSAmt

	--Wheel Output
	WheelOutput(dt)

	--Inputs
	Inputs(dt)

	--Steering
	Steering(dt)

	--Gear
	Gear()

	--Power
	Engine(dt)
end

RunService.Heartbeat:Connect(RuntimeLoop)

local function SlowRuntimeLoop()
	while task.wait(0.125) do -- Runs at 8hz

		--Mobile UI
		if _Tune.Mobile and LastInputWasMobile then
			valueCache.Jump.Visible = _VelocityMagnitude < 5
		end

		--Automatic Transmission
		if _TMode == "Auto" then Auto() end

		--Flip
		if _Tune.AutoFlip then Flip() end

		--Set GlobalTemperature
		GlobalTemperature = workspace:GetAttribute("GlobalTemperature") or 22

	end
end
task.spawn(SlowRuntimeLoop)
--[[END]]