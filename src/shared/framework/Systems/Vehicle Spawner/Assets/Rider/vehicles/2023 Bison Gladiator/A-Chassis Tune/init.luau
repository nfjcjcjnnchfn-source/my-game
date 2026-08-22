--[[	
		             _____ _                   _     
	     /\         / ____| |                 (_)    
	    /  \ ______| |    | |__   __ _ ___ ___ _ ___ 
	   / /\ \______| |    | '_ \ / _` / __/ __| / __|
	  / ____ \     | |____| | | | (_| \__ \__ \ \__ \
	 /_/    \_\     \_____|_| |_|\__,_|___/___/_|___/
	 	Version 1.7
--]]

local Tune = {}

--[[Misc]]
Tune.LoadDelay		= 2			    -- Delay before initializing chassis (in seconds)
Tune.AutoStart		= true		    -- Set to false if using manual ignition plugin
Tune.AutoFlip		= true		    -- Set to false if using manual flip plugin
Tune.Mobile			= true			-- Set to false if using a 3rd party mobile support method.
Tune.FlipType		= "New"			-- "New" uses AlignOrientation, "Old" uses BodyGyro. This really only needs to be changed for plugin compatibility.

--[[Wheel Alignment]]
--[Values are in degrees]
Tune.FCamber		= -0.8		-- Slightly negative camber for better grip during body roll in off-road situations.
Tune.RCamber		= -0.8		-- Consistent camber for rear.
Tune.FCaster		= 5.5		-- Increased caster for improved straight-line stability at speed and better steering self-centering.
Tune.RCaster		= 0			-- Caster is primarily for front wheels.
Tune.FToe			= 0.1		-- Slight positive toe-in for front to improve stability.
Tune.RToe			= 0.1		-- Slight positive toe-in for rear for stability.

--[[Weight and CG]]
Tune.Weight			= 2300		-- Increased weight for a more planted feel and to handle rough terrain better.
Tune.WeightBSize	= {			-- Larger brick to accommodate the increased weight.
	--[[Width]]			1900	,
	--[[Height]]		1700	,
	--[[Length]]		5000	}
Tune.WeightDist		= 52		-- Slight rear bias for better traction during climbs and off-road driving.
Tune.CGHeight		= .2		-- Higher Center of Gravity is expected in an off-road vehicle, but kept moderate to avoid excessive rollovers.
Tune.WBVisible		= false		-- Makes the weight brick visible

Tune.GravComp		= 35		-- Default workspace gravity is suitable for most off-road scenarios.

--Unsprung Weight
Tune.FWheelWeight	= 35		-- Heavier wheels and tires for off-road use.
Tune.RWheelWeight	= 36		-- Slightly heavier rear for balance.

Tune.AxleSize		= 2.0		-- Increased axle size for durability and to handle the increased weight and forces.
Tune.AxleDensity	= .15		-- Slightly increased density for a more robust feel.
Tune.CustomSuspensionDensity	= 0	-- Density of suspension joints, only applies to custom suspension. (0 makes them massless)

--[[Suspension]]
Tune.SuspensionEnabled	= true	-- Enables suspension, true or false

--Front Strut
Tune.FSusStiffness	= 7.5		-- Softer spring stiffness for better articulation over obstacles and a more comfortable ride.
Tune.FSusDamping	= 4.0		-- Moderate damping to control spring oscillations without being too stiff.
Tune.FSwayBar		= 2.5		-- Reduced sway bar force to allow for more independent wheel travel and better articulation over uneven terrain.

Tune.FSusLength		= 1.5		-- Increased base spring length for greater ground clearance.
Tune.FPreCompress	= .3		-- Moderate pre-compression to maintain some ride height.
Tune.FExtensionLim	= 1.2		-- Significantly increased extension travel for better articulation over large bumps and obstacles.
Tune.FCompressLim	= .6		-- Increased compression travel for handling dips and compressions.

--Rear Strut
Tune.RSusStiffness	= 8.0		-- Slightly stiffer rear springs to handle the load and maintain stability under acceleration.
Tune.RSusDamping	= 4.5		-- Slightly higher damping for the rear to manage the increased weight and momentum.
Tune.RSwayBar		= 2.0		-- Even lower sway bar force for the rear to maximize articulation.

Tune.RSusLength		= 1.5		-- Consistent increased base spring length for rear.
Tune.RPreCompress	= .3		-- Consistent pre-compression for rear.
Tune.RExtensionLim	= 1.2		-- Significantly increased extension travel for rear.
Tune.RCompressLim	= .6		-- Increased compression travel for rear.

--Old Suspension Settings, applies if there is no SuspensionGeometry for the respective wheel
Tune.FSusAngle		= 80		-- Spring Angle (degrees from horizontal)
Tune.FWsBoneLen		= 4			-- Wishbone Length
Tune.FWsBoneAngle	= 0			-- Wishbone angle (degrees from horizontal)
Tune.FAnchorOffset	= {			-- Suspension anchor point offset (relative to center of wheel)
	--[[Lateral]]		-.4		,	-- positive = outward
	--[[Vertical]]		-.5		,	-- positive = upward
	--[[Forward]]		0		}	-- positive = forward
Tune.FSpringOffset	= {			-- Suspension anchor point offset (relative to ABOVE anchor offset) (Avxnturador)
	--[[Lateral]]		0		,	-- positive = outward
	--[[Vertical]]		0		,	-- positive = upward
	--[[Forward]]		0		}	-- positive = forward

Tune.RSusAngle		= 80		-- Spring Angle (degrees from horizontal)
Tune.RWsBoneLen		= 4			-- Wishbone Length
Tune.RWsBoneAngle	= 0			-- Wishbone angle (degrees from horizontal)
Tune.RAnchorOffset	= {			-- Suspension anchor point offset (relative to center of wheel)
	--[[Lateral]]		-.4		,	-- positive = outward
	--[[Vertical]]		-.5		,	-- positive = upward
	--[[Forward]]		0		}	-- positive = forward
Tune.RSpringOffset	= {			-- Suspension anchor point offset (relative to ABOVE anchor offset) (Avxnturador)
	--[[Lateral]]		0		,	-- positive = outward
	--[[Vertical]]		0		,	-- positive = upward
	--[[Forward]]		0		}	-- positive = forward

--Aesthetics
Tune.SusVisible		= false			-- Suspension Visible
Tune.SpringsVisible	= false			-- Springs Visible
Tune.SusRadius		= .25			-- Slightly thicker springs for visual robustness.
Tune.SusThickness	= .15			-- Slightly thicker springs for visual robustness.
Tune.SusColor		= "Dark stone grey"	-- Spring Color [BrickColor] - A more rugged color.
Tune.SusCoilCount	= 6				-- Spring Coil Count

--[[Steering]]
-- Front wheel steering
Tune.SteeringType		= "Auto"		-- This can be "Auto" or "Manual".

-- "Auto" Steering type somewhat realistically calculates steering angle for you
Tune.SteerRatio			= 16/1		-- Slightly slower steering ratio for more precise control at low speeds off-road.
Tune.LockToLock			= 3.0		-- More turns lock-to-lock for finer steering adjustments.
Tune.Ackerman			= 1.0		-- Standard Ackerman for good turning radius.

-- "Manual" steering type allows you to manually set the angle of the wheels
Tune.SteerInner			= 39		-- Inner wheel steering (in degrees)
Tune.SteerOuter			= 36		-- Outer wheel steering (in degrees)

-- Steer speed tuning
Tune.SteerSpeed			= .06		-- Slightly slower steering input for more control.
Tune.ReturnSpeed		= .12		-- Slightly slower return speed.
Tune.ContlrSteerSpeed	= 0			-- Controller version of steer speed (0 or less to be the same as SteerSpeed)
Tune.ContlrReturnSpeed	= 0			-- Controller version of return speed (0 or less to be the same as ReturnSpeed)
Tune.MSteerUsesContlr	= true		-- Set to true if you want mouse steering to use controller settings.

-- Steer Decay
Tune.SteerDecay			= 200		-- Lowered to maintain steering responsiveness at lower off-road speeds.
Tune.SteerSpeedDecay	= 180		-- Lowered for better steering feel at lower speeds.
Tune.MinSteer			= 30		-- Increased minimum steering for better control in tight spots.
Tune.MinSteerSpeed		= 30		-- Increased minimum steering speed for better control in tight spots.
Tune.MSteerExp			= 1.2		-- Slightly increased mouse steering exponential for more precise low-speed inputs.

-- Counter-steer
Tune.CSEnabled			= true		-- Enables or disables countersteering
Tune.CSAmt				= 90		-- Slightly reduced countersteer amount to avoid overcorrection in tricky terrain.
Tune.CSSteerThresh		= 15		-- Slightly higher threshold for countersteering to activate, preventing unwanted inputs.
Tune.CSSpeedThresh		= 15		-- Slightly higher speed threshold for countersteering to activate.

-- Four Wheel Steering
Tune.FWSteer			= "Speed"	-- Engaging rear-wheel steering at speed can help with stability on rough terrain and tighter turns.
Tune.RSteerOuter		= 8			-- Moderate rear steering angle.
Tune.RSteerInner		= 8			-- Moderate rear steering angle.
Tune.RSteerSpeed		= 40		-- Rear steering activates at a moderate speed for off-road utility.
Tune.RSteerDecay		= 250		-- Decent decay for rear steering.

Tune.RSteerD				= 1000		-- Rear Steering Damping (old only)
Tune.RSteerP				= 50000		-- Rear Steering Aggressiveness (old only)
Tune.RSteerMaxTorque		= 20000		-- Rear Steering Force (old only)

-- Steering aggressiveness
Tune.SteerSmoothing		= 2			-- The lower, the smoother the steering will arrive at max angle.
Tune.PowerSteeringType	= "New"		-- "New" uses AlignOrientation. This may cause problems.
-- "Old" uses BodyGyro.
Tune.SteerD				= 1000		-- Steering Damping (old only)
Tune.SteerP				= 50000		-- Steering Aggressiveness (old only)
Tune.SteerMaxTorque		= 20000		-- Steering Force (old only)

--[[Engine (Detomiks)]]

-- *USE THE GRAPH BELOW TO PROPERLY TUNE THE ENGINE.*
-- https://www.desmos.com/calculator/ctqn4yv4jb

-- To import engines prior to 1.7, consult the README.

Tune.CustomEngineCalculations	= false		-- Enables the use of the CustomEngine module. Even if enabled, please do not remove the default engine values.

-- Naturally Aspirated Engine
Tune.Engine 		= true		-- Standard gasoline engine for the Gladiator.

Tune.PeakTorque				= 350		-- Increased peak torque for climbing and overcoming obstacles.
Tune.PeakTorqueRPM			= 3200		-- Torque peak at lower RPM for better off-road grunt.

Tune.IdleRPM				= 900		-- Lower idle RPM for better fuel economy and stability when stopped.
Tune.IdleDamping			= 4000		-- Moderate idle damping to keep the engine from stalling on inclines.
Tune.IdleTorque				= 150		-- Higher idle torque for better initial pull.
Tune.IdleTorqueCurve		= 0.6		-- Slightly more aggressive torque curve from idle.

Tune.Redline				= 5500		-- Lower redline to prevent over-revving the engine in off-road situations.
Tune.RedlineTorque			= 120		-- Reduced torque at redline as it's not the focus.
Tune.RedlineTorqueCurve		= 0.5		-- Smoother torque curve towards the redline.

Tune.ShiftRPM				= 4800		-- Shifting at a lower RPM to keep the engine in its torque band.
Tune.PeakRPM				= Tune.ShiftRPM		-- This is deprecated, only used for plugin compatibility.

Tune.VVLTorque				= 0		-- Variable Valve Lift (VVL, aka VTEC)'s amount of torque. Set this to 0 to turn off.
Tune.VVLRPM					= 4500		-- When VVL activates in RPM.
Tune.VVLTime				= 500		-- How long it takes for VVL to activate in RPM.
Tune.VVLCurve				= 0.002		-- The shape of the curve during VVL activation.

Tune.HPLimit				= 0			-- The horsepower limit of the engine (set to 0 to turn off).

-- Electric Engine
Tune.Electric		= false		-- Not an electric or hybrid configuration.

Tune.E_Torque				= 1050		-- The amount of electric torque in lb-ft.
Tune.E_TransitionRPM		= 4600		-- When the torque begins decaying.

Tune.E_Redline				= 20000		-- The maximum RPM of the electric motor.
Tune.E_RedlineTorque		= 205		-- How much torque is made at the maximum RPM.

Tune.E_Curve				= 0.84		-- The shape of the curve between TransitionRPM and the redline.

-- Turbocharger
Tune.Turbochargers	= 0				-- No turbocharger for a more predictable and linear power delivery, crucial for off-road control.

Tune.T_Boost			= 6.7		-- The maximum amount of boost of one turbocharger in PSI.
Tune.T_PeakRPM			= 5020		-- When the turbo reaches maximum boost.

Tune.T_IdleBoost		= 1.2		-- How much boost is made at idle.
Tune.T_Curve			= 0.2		-- The shape of the boost curve between idle and PeakRPM.

Tune.T_Efficiency		= 5			-- How much torque is made with 1 PSI.

Tune.T_Size				= 9.1		-- Turbo size, larger = less boost from horsepower
Tune.T_SpoolIncrease	= .06		-- Throttle response of the turbo. (Higher = more responsive, ranges from 0 to 1)
Tune.T_SpoolDecrease	= .03		-- Throttle response of the turbo. (Higher = more responsive, ranges from 0 to 1)

-- Supercharger
Tune.Superchargers	= 0			-- No supercharger for linear power delivery.

Tune.S_Boost			= 8			-- The maximum amount of boost of one supercharger in PSI.
Tune.S_PeakRPM			= 5500		-- When the supercharger reaches its maximum boost.

Tune.S_IdleBoost		= 6.1		-- The amount of boost at idle.
Tune.S_IdleCurve		= 0.31		-- The shape of the boost curve between idle and PeakRPM.

Tune.S_RedlineBoost		= 5.6		-- The amount of boost at redline.
Tune.S_RedlineCurve		= 0.187		-- The shape of the boost curve between PeakRPM and redline.

Tune.S_Efficiency		= 4.34		-- How much torque is made with 1 PSI.

Tune.S_Response			= .1		-- Throttle response of the supercharger. (Higher = more responsive, ranges from 0 to 1)


-- Ignition
Tune.IgnitionRPM	= 1000		-- Lower ignition RPM for easier starting in off-road conditions.
Tune.IgnitionAccel	= 25		-- Slower ignition acceleration for a more controlled start.
Tune.IgnitionMinRPM	= 700		-- Lower minimum RPM for starting.

-- Throttle and brake input
Tune.ThrotAccel		= .08		-- Slightly more responsive throttle acceleration for better immediate power.
Tune.ThrotDecel		= .15		-- Moderate throttle deceleration.
Tune.BrakeAccel		= .1		-- Brake acceleration, applied per tick
Tune.BrakeDecel		= .25		-- Slightly stronger brake deceleration for better stopping power.

-- Engine speed
Tune.RevAccel		= 150		-- Lower rev acceleration when clutch is on for smoother revving.
Tune.RevDecay		= 25		-- Slower rev decay when clutch is on.
Tune.RevDecayRPM	= 50		-- Slower rev decay from engine speed.
Tune.RevBounce		= 200		-- Reduced rev bounce to prevent excessive RPM fluctuations.

Tune.Flywheel		= 1200		-- Increased flywheel weight for smoother, more stable RPMs, ideal for crawling and maintaining momentum.
Tune.DumpMult		= 1.0		-- Flywheel energy multiplier when dumping the clutch (keep at 1.0 for the best result).

Tune.IdleThrottle	= 8			-- Slightly higher idle throttle to help maintain momentum on inclines.
Tune.RemoveCreep	= false		-- Disabled to allow for natural crawling momentum.

Tune.InclineComp	= 1.2	    -- Increased torque compensation for inclines to aid in climbing.

--[[Drivetrain]]
Tune.Config			= "AWD"		-- All-Wheel Drive for maximum traction in off-road conditions.
Tune.TorqueVector	= 0.1		-- Slight rear bias for better traction during climbs, but not so much as to compromise front steering.

-- Options for a limited slip differential (LuaInt)
-- *You can set all of these values to 0 to achieve an open differential.
Tune.FDiffPower		= 40		-- Higher front diff power for better traction under throttle.
Tune.FDiffCoast		= 35		-- Moderate front diff coast for stability off-throttle.
Tune.FDiffPreload	= 30		-- Moderate front diff preload for quicker engagement.
Tune.RDiffPower		= 50		-- Higher rear diff power for maximum traction during climbs.
Tune.RDiffCoast		= 40		-- Higher rear diff coast for improved stability.
Tune.RDiffPreload	= 40		-- Higher rear diff preload for strong lock-up.

-- Traction Control Settings
Tune.TCSEnabled		= true		-- Implements TCS for improved traction on slippery surfaces.
Tune.TCSThreshold	= 5			-- Lower threshold for TCS to engage sooner.
Tune.TCSGradient	= 5			-- Smoother gradient for TCS engagement.
Tune.TCSLimit		= 5			-- Slightly more torque allowed before full reduction.

-- Electronic Stability Control Settings
Tune.ESCEnabled		= true		-- Implements ESC. TCS MUST ALSO BE ENABLED. This uses the same keybind as TCS.
Tune.ESCVector		= 0.1		-- Slight rear bias for ESC, complementing the torque vectoring.
Tune.ESCThreshold	= 0.9		-- Slightly higher threshold to allow for more driver input before ESC intervenes.
Tune.ESCSpeed		= 25		-- Lower minimum speed for ESC to be active, important for low-speed off-road maneuvers.
Tune.ESCThrottle	= 70		-- Allows a good amount of throttle to be used by ESC.
Tune.ESCBrake		= 70		-- Allows a good amount of brake to be used by ESC.

--[[Transmission]]
Tune.Clutch			= true		-- Implements a realistic clutch for manual control.

Tune.TransModes		= {"Auto", "Semi","Manual"}												--[[
	[Modes]
		"Auto"		: Automatic shifting
		"Semi"		: Clutchless manual shifting, dual clutch transmission
		"Manual"	: Manual shifting with clutch

		>Include within brackets
			eg: {"Semi"} or {"Auto", "Manual"}
	>First mode is default mode													]]
-- Default to Manual for off-road control.

Tune.ClutchMode		= "New"												--[[
	[Modes]
		"New"		: Speed controls clutch engagement			(AC6C V1.2)
		"Old"		: Speed and RPM control clutch engagement	(AC6C V1.1)		]]
-- Old clutch mode for better control over engagement.

Tune.ClutchType 	= "Clutch"										--[[
	[Types]
		"Clutch"			: Standard clutch, recommended
		"TorqueConverter"	: Torque converter, keeps RPM up
		"CVT"				: Continously Variable Transmission
																		]]
--[[Transmission]]
--Transmission Settings
Tune.Stall			= false		-- Stalling, enables the car to stall. An ignition plugin would be necessary. Disables if Tune.Clutch is false.
Tune.ClutchRel		= false		-- If true, the driver must let off the gas before shifting to a higher gear. Recommended false for beginners. (Enabling for more realistic control)
Tune.ClutchEngage	= 15		-- Slightly slower clutch engagement for smoother starts and gear changes.
Tune.SpeedEngage 	= 30		-- Speed the clutch fully engages at (Based on km/h)

--Clutch: "Old" mode
Tune.ClutchRPMMult	= 1.0		-- Clutch RPM multiplier, recommended to leave at 1.0

--Torque Converter:
Tune.TQLock 		= false		-- Torque converter starts locking at a certain RPM
Tune.RPMEngage 		= 3500		-- Keeps RPMs to this level until passed

--CVT:
Tune.CVTRPM			= 7000		-- RPM that the CVT wants to keep at full throttle.
Tune.CVTMaxRatio	= 6			-- The gear ratio that the CVT cannot go over.
Tune.CVTMinRatio	= 1			-- The gear ratio that the CVT cannot go under.

--Neutral Rev Limiter (Avxnturador)
Tune.NeutralLimit	= true		-- Enables a different redline RPM for when the car is in neutral
Tune.NeutralRevRPM	= 4000		-- Lower neutral rev limiter to prevent accidental over-revving.
Tune.LimitClutch	= true		-- Will also limit RPMs while the clutch is pressed down.

--Automatic Settings
Tune.AutoShiftMode	= "RPM"												--[[
	[Modes]
		"Speed"		: Shifts based on wheel speed
		"RPM"		: Shifts based on RPM										]]
-- RPM shifting for more consistent power delivery in off-road situations.
Tune.AutoShiftType	= "Rev"												--[[
	[Types]
		"Rev"		: Clutch engages fully once RPM reached			(AC6C V1)
		"DCT"		: Clutch engages after a set time has passed	(AC6.81T)	]]
-- Rev shifting for more direct clutch engagement.
Tune.AutoShiftVers	= "Old"												--[[
	[Versions]
		"New"		: Shift from Reverse, Neutral, and Drive		(AC6.81T)
		"Old"		: Auto shifts into R or D when stopped.			(AC6.52S2)	]]
-- Old auto shift version for more predictable behavior.
Tune.AutoUpThresh	= -200		-- Automatic upshift point 	(relative to peak RPM, positive = Over-rev) - Higher threshold to stay in gear longer.
Tune.AutoDownThresh = 1400		-- Automatic downshift point (relative to peak RPM, positive = Under-rev) - Lower threshold to downshift earlier for more power.

--Automatic: Revmatching
Tune.ShiftThrot		= 100		-- Lower throttle level for revmatching to prevent jerky downshifts.

--Automatic: DCT
Tune.ShiftUpTime	= 0.05		-- Time required to shift into next gear, from a lower gear to a higher one.
Tune.ShiftDnTime	= 0.1		-- Slightly longer downshift time for smoother transitions.

--Gear Ratios
Tune.FinalDrive		= 8.8		-- Higher final drive for better torque multiplication at the wheels.
Tune.Ratios			= {
	--[[Reverse]]	3.5			,	-- Taller reverse gear for better control.
	--[[Neutral]]	0			,
	--[[ 1 ]]		4.5			,	-- Very low first gear for crawling and steep inclines.
	--[[ 2 ]]		3.0			,	-- Lower second gear for climbing and moderate off-road speeds.
	--[[ 3 ]]		2.0			,	-- Balanced third gear for general off-road driving.
	--[[ 4 ]]		1.4			,	-- Slightly taller fourth gear for faster trails.
	--[[ 5 ]]		1.0			,	-- Direct fifth gear.
	--[[ 6 ]]		0.75		,	-- Overdrive sixth gear for highway cruising.
}

Tune.FDMult			= 1.1		-- Increased FD multiplier to further boost torque for off-road challenges.

-- Speed Limiter
Tune.SpeedLimit 	= 140	 		-- Moderate speed limit for highway safety.
Tune.ReverseSpeed	= 25		-- Lower reverse speed limit for better control.
Tune.SLimitGradient	= 3			-- Smoother speed limiter engagement.
Tune.SLimitBrake	= true		-- If true, this will apply the brake if the car is moving too quickly.

--[[Brakes]]
Tune.ExitBrake		= true		-- Set to false if you don't want the car to apply the parking brake when exiting

-- ABS
Tune.ABSEnabled		= true		-- Implements the Antilock Braking System.
Tune.ABSThreshold	= 2			-- Lower threshold for ABS to engage sooner on loose surfaces.
Tune.ABSGradient	= 5			-- Smoother ABS gradient for more controlled braking.
Tune.ABSLimit		= 10		-- Allows slightly more slip before maximum reduction.

-- Forces
Tune.BrakeForce		= 1200		-- Increased brake force for better stopping power.
Tune.BrakeBias		= 0.6		-- Slightly rearward bias for better weight transfer under braking off-road.
Tune.PBrakeForce	= 1200		-- Stronger handbrake for off-road situations.
Tune.PBrakeBias		= 0.2		-- Moderate handbrake bias towards the front.
Tune.EBrakeForce	= 600		-- Increased engine braking force for downhill control.

--[[[Default Controls]]
--Peripheral Deadzones
Tune.Peripherals = {
	MSteerWidth				= 67		,	-- Mouse steering control width	(0 - 100% of screen width)
	MSteerDZone				= 10		,	-- Mouse steering deadzone (0 - 100%)

	ControlLDZone			= 5			,	-- Controller steering L-deadzone (0 - 100%)
	ControlRDZone			= 5			,	-- Controller steering R-deadzone (0 - 100%)
}

--Control Mapping
Tune.Controls = {

	--Keyboard Controls
	--Mode Toggles
	ToggleTCS				= Enum.KeyCode.T					,
	ToggleABS				= Enum.KeyCode.Y					,
	ToggleCS				= Enum.KeyCode.U					,
	ToggleTransMode			= Enum.KeyCode.M					,
	ToggleMouseDrive		= Enum.KeyCode.R					,

	--Primary Controls
	Throttle				= Enum.KeyCode.Up					,
	Brake					= Enum.KeyCode.Down					,
	SteerLeft				= Enum.KeyCode.Left					,
	SteerRight				= Enum.KeyCode.Right				,

	--Secondary Controls
	Throttle2				= Enum.KeyCode.W					,
	Brake2					= Enum.KeyCode.S					,
	SteerLeft2				= Enum.KeyCode.A					,
	SteerRight2				= Enum.KeyCode.D					,

	--Manual Transmission
	ShiftUp					= Enum.KeyCode.E					,
	ShiftDown				= Enum.KeyCode.Q					,
	Clutch					= Enum.KeyCode.LeftShift			,

	--Handbrake
	PBrake					= Enum.KeyCode.P					,

	--Mouse Controls
	MouseThrottle			= Enum.UserInputType.MouseButton1	,
	MouseBrake				= Enum.UserInputType.MouseButton2	,
	MouseClutch				= Enum.KeyCode.W					,
	MouseShiftUp			= Enum.KeyCode.E					,
	MouseShiftDown			= Enum.KeyCode.Q					,
	MousePBrake				= Enum.KeyCode.LeftShift			,

	--Controller Mapping
	ContlrThrottle			= Enum.KeyCode.ButtonR2				,
	ContlrBrake				= Enum.KeyCode.ButtonL2				,
	ContlrSteer				= Enum.KeyCode.Thumbstick1			,
	ContlrShiftUp			= Enum.KeyCode.ButtonY				,
	ContlrShiftDown			= Enum.KeyCode.ButtonX				,
	ContlrClutch			= Enum.KeyCode.ButtonR1				,
	ContlrPBrake			= Enum.KeyCode.ButtonL1				,
	ContlrToggleTMode		= Enum.KeyCode.DPadUp				,
	ContlrToggleTCS			= Enum.KeyCode.DPadDown				,
	ContlrToggleABS			= Enum.KeyCode.DPadRight			,
	ContlrToggleCS			= Enum.KeyCode.DPadLeft				,
}

return Tune