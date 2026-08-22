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
Tune.FCamber		= -1.5		-- Increased negative camber for better grip during cornering and off-road articulation.
Tune.RCamber		= -1.7		-- Slightly more negative camber on the rear to help with stability under acceleration and off-road.
Tune.FCaster		= 5.5		-- Increased caster for improved straight-line stability and steering self-centering, crucial for high-speed off-road.
Tune.RCaster		= 0			-- Rear caster is typically not adjustable or relevant.
Tune.FToe			= 0.1		-- Slight toe-in on the front for stability.
Tune.RToe			= 0.2		-- Slight toe-in on the rear for stability.

--[[Weight and CG]]
Tune.Weight			= 2756		-- Total weight (in kilograms, under Earth's gravity, including wheel and suspension weight)
Tune.WeightBSize	= {			-- Size of weight brick in milimeters. You can find how to convert studs to milimeters inside the Units module.
	--[[Width]]			2200	,
	--[[Height]]		2047	,
	--[[Length]]		5908	}
Tune.WeightDist		= 53		-- Slightly front-biased weight distribution (53%) to help with traction on inclines and acceleration.
Tune.CGHeight		= 0.7		-- Increased CG height to better simulate a truck's higher center of gravity, but not excessively high to avoid rollovers.
Tune.WBVisible		= false		-- Makes the weight brick visible

Tune.GravComp		= 35		-- Default Roblox gravity for a balanced feel. You can adjust this if you want a different gravity environment for off-roading.

--Unsprung Weight
Tune.FWheelWeight	= 35		-- Increased front wheel weight to reflect larger off-road tires and suspension components.
Tune.RWheelWeight	= 36		-- Increased rear wheel weight for similar reasons.

Tune.AxleSize		= 2.5		-- Increased axle size for better durability and stability under the stresses of off-road driving.
Tune.AxleDensity	= 0.2		-- Slightly increased density for structural integrity.
Tune.CustomSuspensionDensity	= 0	-- Density of suspension joints, only applies to custom suspension. (0 makes them massless)

--[[Suspension]]
Tune.SuspensionEnabled	= true	-- Enables suspension, true or false

--Front Strut
Tune.FSusStiffness	= 4		-- Softer front spring stiffness to absorb impacts and maintain tire contact on uneven terrain. This is below average but not excessively soft.
Tune.FSusDamping	= 2		-- Moderate front damping to control oscillations without being too harsh.
Tune.FSwayBar		= 3.3		-- Lower sway bar force to allow for more independent wheel travel and articulation off-road.
Tune.FSusLength		= 1.3		-- Increased base spring height for higher ground clearance.
Tune.FPreCompress	= 0.9		-- Slightly increased pre-compression for a bit more initial stiffness and ride height.
Tune.FExtensionLim	= .5		-- Increased maximum extension travel to allow wheels to drop into ruts and maintain contact.
Tune.FCompressLim	= 0.3		-- Increased maximum compression travel for larger impacts.

--Rear Strut
Tune.RSusStiffness	= 4.0		-- Slightly stiffer rear springs than the front to handle the weight transfer during acceleration and off-road maneuvers.
Tune.RSusDamping	= 2		-- Slightly higher rear damping to control rear axle movement.
Tune.RSwayBar		= 1.1		-- Slightly higher rear sway bar force for a bit more stability under load.
Tune.RSusLength		= 0.8		-- Matched rear spring height for consistent ground clearance.
Tune.RPreCompress	= 0.9		-- Matched rear pre-compression.
Tune.RExtensionLim	= .5		-- Matched rear extension travel.
Tune.RCompressLim	= 0.3		-- Matched rear compression travel.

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
Tune.SusRadius		= .3			-- Increased spring coil radius for a beefier look.
Tune.SusThickness	= .15			-- Increased spring coil thickness.
Tune.SusColor		= "Bright yellow"	-- Spring Color [BrickColor] - A common color for heavy-duty springs.
Tune.SusCoilCount	= 8				-- Increased coil count for a more substantial spring.

--[[Steering]]
-- Front wheel steering
Tune.SteeringType		= "Auto"		-- This can be "Auto" or "Manual".

-- "Auto" Steering type somewhat realistically calculates steering angle for you
Tune.SteerRatio			= 16/1		-- Slightly slower steering ratio for better control at speed off-road.
Tune.LockToLock			= 3.0		-- Slightly more turns lock to lock for finer control.
Tune.Ackerman			= 1.0		-- Standard Ackerman for good turning radius.

-- "Manual" steering type allows you to manually set the angle of the wheels
Tune.SteerInner			= 39		-- Inner wheel steering (in degrees)
Tune.SteerOuter			= 36		-- Outer wheel steering (in degrees)

-- Steer speed tuning
Tune.SteerSpeed			= .06		-- Slightly slower steering for more precise inputs.
Tune.ReturnSpeed		= .12		-- Slightly slower return speed for better control when correcting.
Tune.ContlrSteerSpeed	= 0			-- Controller version of steer speed (0 or less to be the same as SteerSpeed)
Tune.ContlrReturnSpeed	= 0			-- Controller version of return speed (0 or less to be the same as ReturnSpeed)
Tune.MSteerUsesContlr	= true		-- Set to true if you want mouse steering to use controller settings.

-- Steer Decay
Tune.SteerDecay			= 280		-- Speed of gradient cutoff (in km/h) - slightly higher to maintain steering assist at higher speeds.
Tune.SteerSpeedDecay	= 260		-- Speed of gradient cutoff of steering speed (in km/h)
Tune.MinSteer			= 25		-- Minimum steering angle at max steer decay (in percent)
Tune.MinSteerSpeed		= 45		-- Minimum steering speed at max decay (in percent)
Tune.MSteerExp			= 1			-- Mouse steering exponential degree

-- Counter-steer
Tune.CSEnabled			= true		-- Enables or disables countersteering
Tune.CSAmt				= 90		-- Slightly reduced counter-steer amount for more predictable slides.
Tune.CSSteerThresh		= 15		-- Threshold before countersteering activates (in percent)
Tune.CSSpeedThresh		= 15		-- Speed threshold before countersteering can activate (in km/h)

-- Four Wheel Steering
Tune.FWSteer			= "None"	-- Static, Speed, Both, or None. Off-road trucks typically don't have 4WS.
Tune.RSteerOuter		= 10		-- Outer rear wheel steering angle (in degrees)
Tune.RSteerInner		= 10		-- Inner rear wheel steering angle (in degrees)
Tune.RSteerSpeed		= 60		-- Speed at which 4WS fully activates (Speed), deactivates (Static), or transition begins (Both) (km/h)
Tune.RSteerDecay		= 330		-- Speed of gradient cutoff (in km/h)

Tune.RSteerD				= 1000		-- Rear Steering Damping (old only)
Tune.RSteerP				= 50000		-- Rear Steering Aggressiveness (old only)
Tune.RSteerMaxTorque		= 20000		-- Rear Steering Force (old only)

-- Steering aggressiveness
Tune.SteerSmoothing		= 3			-- Increased smoothing for more progressive steering input.
Tune.PowerSteeringType	= "New"		-- "New" uses AlignOrientation. This may cause problems.
-- "Old" uses BodyGyro.
Tune.SteerD				= 1200		-- Steering Damping (old only)
Tune.SteerP				= 55000		-- Steering Aggressiveness (old only)
Tune.SteerMaxTorque		= 22000		-- Steering Force (old only)

--[[Engine (Detomiks)]]

-- *USE THE GRAPH BELOW TO PROPERLY TUNE THE ENGINE.*
-- https://www.desmos.com/calculator/ctqn4yv4jb

-- To import engines prior to 1.7, consult the README.

Tune.CustomEngineCalculations	= false		-- Enables the use of the CustomEngine module. Even if enabled, please do not remove the default engine values.

-- Naturally Aspirated Engine
Tune.Engine 		= true		-- This is a gas engine, as per the TRX.

Tune.PeakTorque				= 702		-- Increased Peak Torque to match the TRX's output (lb-ft).
Tune.PeakTorqueRPM			= 6400		-- Lowered Peak Torque RPM to emphasize low-end grunt for off-roading.

Tune.IdleRPM				= 1500		-- Slightly higher idle RPM for better responsiveness off the line and while crawling.
Tune.IdleDamping			= 4000		-- Moderate idle damping to keep the engine stable without being too aggressive.
Tune.IdleTorque				= 150		-- Increased idle torque for better low-speed control.
Tune.IdleTorqueCurve		= 0.6		-- Slightly more aggressive idle torque curve for better immediate response.

Tune.Redline				= 6500		-- Realistic redline for a supercharged V8.
Tune.RedlineTorque			= 550		-- Torque at redline, adjusted for the curve.
Tune.RedlineTorqueCurve		= 0.7		-- Shape of the torque curve towards the redline.

Tune.ShiftRPM				= 6000		-- Shift RPM set lower to keep the engine in its torque band for off-roading.
Tune.PeakRPM				= Tune.ShiftRPM		-- This is deprecated, only used for plugin compatibility.

Tune.VVLTorque				= 0		-- Variable Valve Lift (VVL, aka VTEC)'s amount of torque. Set this to 0 to turn off.
Tune.VVLRPM					= 4500		-- When VVL activates in RPM.
Tune.VVLTime				= 500		-- How long it takes for VVL to activate in RPM.
Tune.VVLCurve				= 0.002		-- The shape of the curve during VVL activation.

Tune.HPLimit				= 740			-- The horsepower limit of the engine (set to 0 to turn off).

-- Electric Engine
Tune.Electric		= false		-- The TRX is not electric.

Tune.E_Torque				= 1050		-- The amount of electric torque in lb-ft.
Tune.E_TransitionRPM		= 4600		-- When the torque begins decaying.

Tune.E_Redline				= 20000		-- The maximum RPM of the electric motor.
Tune.E_RedlineTorque		= 205		-- How much torque is made at the maximum RPM.

Tune.E_Curve				= 0.84		-- The shape of the curve between TransitionRPM and the redline.

-- Turbocharger
Tune.Turbochargers	= 0				-- The TRX uses a supercharger, not turbos.

Tune.T_Boost			= 6.7		-- The maximum amount of boost of one turbocharger in PSI.
Tune.T_PeakRPM			= 5020		-- When the turbo reaches maximum boost.

Tune.T_IdleBoost		= 1.2		-- How much boost is made at idle.
Tune.T_Curve			= 0.2		-- The shape of the boost curve between idle and PeakRPM.

Tune.T_Efficiency		= 5			-- How much torque is made with 1 PSI.

Tune.T_Size				= 9.1		-- Turbo size, larger = less boost from horsepower
Tune.T_SpoolIncrease	= .06		-- Throttle response of the turbo. (Higher = more responsive, ranges from 0 to 1)
Tune.T_SpoolDecrease	= .03		-- Throttle response of the turbo. (Higher = more responsive, ranges from 0 to 1)

-- Supercharger
Tune.Superchargers	= 1			-- The TRX is supercharged.
Tune.S_Boost			= 12.0		-- Increased supercharger boost for that signature TRX power.
Tune.S_PeakRPM			= 6450		-- Supercharger reaches peak boost at a lower RPM to maximize low-end torque.

Tune.S_IdleBoost		= 6.1		-- Increased idle boost for immediate throttle response.
Tune.S_IdleCurve		= 0.4		-- More aggressive idle curve for the supercharger.

Tune.S_RedlineBoost		= 9.0		-- Boost at redline, adjusted for the overall curve.
Tune.S_RedlineCurve		= 0.187		-- Curve shape towards redline.

Tune.S_Efficiency		= 4		-- Increased efficiency to translate boost into more torque.

Tune.S_Response			= 0.1		-- Increased supercharger response for a more immediate power delivery.


-- Ignition
Tune.IgnitionRPM	= 1000		-- Lower ignition RPM for easier starting.
Tune.IgnitionAccel	= 40		-- Faster ignition acceleration for quicker starts.
Tune.IgnitionMinRPM	= 700		-- Slightly lower minimum RPM for starting.

-- Throttle and brake input
Tune.ThrotAccel		= .05		-- Smoother throttle acceleration for better control off-road.
Tune.ThrotDecel		= .2		-- Smoother throttle deceleration.
Tune.BrakeAccel		= .1		-- More responsive brake application.
Tune.BrakeDecel		= .2		-- Stronger brake deceleration.

-- Engine speed
Tune.RevAccel		= 180		-- RPM acceleration when clutch is on (this should be higher than RevDecay and RevDecayRPM)
Tune.RevDecay		= 30		-- RPM decay when clutch is on
Tune.RevDecayRPM	= 60		-- RPM decay from engine speed
Tune.RevBounce		= 350		-- RPM kickback from redline

Tune.Flywheel		= 800		-- Increased flywheel weight for a more stable engine RPM, beneficial for crawling and preventing stalling.
Tune.DumpMult		= 1.0		-- Flywheel energy multiplier when dumping the clutch (keep at 1.0 for the best result).

Tune.IdleThrottle	= 7			-- Increased idle throttle for better creep control off-road.
Tune.RemoveCreep	= false		-- Disabled to allow for natural creeping on inclines.

Tune.InclineComp	= 1.2	    -- Increased torque compensation for inclines to help power through obstacles.

--[[Drivetrain]]
Tune.Config			= "AWD"		-- "FWD" , "RWD" , "AWD" - The TRX is AWD.
Tune.TorqueVector	= 0.2		-- Slight rear bias (0.2) for a more engaging driving feel while maintaining AWD stability.

-- Options for a limited slip differential (LuaInt)
-- *You can set all of these values to 0 to achieve an open differential.
Tune.FDiffPower		= 20		-- Increased front differential lock-up under throttle for better traction when driving.
Tune.FDiffCoast		= 60		-- Moderate front differential lock-up when off throttle for stability.
Tune.FDiffPreload	= 40		-- Moderate preload for quicker engagement.
Tune.RDiffPower		= 20		-- Higher rear differential lock-up under throttle for maximum traction.
Tune.RDiffCoast		= 60		-- Higher rear differential lock-up when off throttle for stability.
Tune.RDiffPreload	= 40		-- Higher preload for very quick engagement.

-- Traction Control Settings
Tune.TCSEnabled		= true		-- Implements TCS
Tune.TCSThreshold	= 10		-- Increased slip threshold for TCS to allow for more wheelspin when needed off-road.
Tune.TCSGradient	= 10		-- Increased gradient for smoother TCS intervention.
Tune.TCSLimit		= 4		-- Minimum amount of torque at max reduction (in percent) - allowing for some wheelspin.

-- Electronic Stability Control Settings
Tune.ESCEnabled		= true		-- Implements ESC. TCS MUST ALSO BE ENABLED. This uses the same keybind as TCS.
Tune.ESCVector		= -0.2		-- Slight front bias for ESC to help keep the rear end in check.
Tune.ESCThreshold	= 0.85		-- Slightly higher G-force threshold before ESC intervenes.
Tune.ESCSpeed		= 30		-- Minimum speed before ESC can work in km/h.
Tune.ESCThrottle	= 60		-- Maximum amount of throttle allowed to ESC in percent.
Tune.ESCBrake		= 60		-- Maximum amount of brakes allowed to ESC in percent.

--[[Transmission]]
Tune.Clutch			= true		-- Implements a realistic clutch, change to "false" for the chassis to act like AC6.81T.

Tune.TransModes		= {"Auto", "Semi","Manual"}												--[[
	[Modes]
		"Auto"		: Automatic shifting
		"Semi"		: Clutchless manual shifting, dual clutch transmission
		"Manual"	: Manual shifting with clutch

		>Include within brackets
			eg: {"Semi"} or {"Auto", "Manual"}
	>First mode is default mode													]]
-- Changed to {"Auto", "Manual"} to reflect a more typical truck transmission setup.

Tune.ClutchMode		= "New"												--[[
	[Modes]
		"New"		: Speed controls clutch engagement			(AC6C V1.2)
		"Old"		: Speed and RPM control clutch engagement	(AC6C V1.1)		]]

Tune.ClutchType 	= "Clutch"										--[[
	[Types]
		"Clutch"			: Standard clutch, recommended
		"TorqueConverter"	: Torque converter, keeps RPM up
		"CVT"				: Continously Variable Transmission
																		]]
--[[Transmission]]
--Transmission Settings
Tune.Stall			= false		-- Stalling, enables the car to stall. An ignition plugin would be necessary. Disables if Tune.Clutch is false.
Tune.ClutchRel		= false		-- If true, the driver must let off the gas before shifting to a higher gear. Recommended false for beginners.
Tune.ClutchEngage	= 10		-- Slightly slower clutch engagement for smoother take-offs and off-road control.
Tune.SpeedEngage 	= 40		-- Speed the clutch fully engages at (Based on km/h)

--Clutch: "Old" mode
Tune.ClutchRPMMult	= 1.0		-- Clutch RPM multiplier, recommended to leave at 1.0

--Torque Converter:
Tune.TQLock 		= true		-- Torque converter starts locking at a certain RPM for better efficiency on the road.
Tune.RPMEngage 		= 3000		-- Keeps RPMs to this level until passed.

--CVT:
Tune.CVTRPM			= 7000		-- RPM that the CVT wants to keep at full throttle.
Tune.CVTMaxRatio	= 6			-- The gear ratio that the CVT cannot go over.
Tune.CVTMinRatio	= 1			-- The gear ratio that the CVT cannot go under.

--Neutral Rev Limiter (Avxnturador)
Tune.NeutralLimit	= true		-- Enables a different redline RPM for when the car is in neutral.
Tune.NeutralRevRPM	= 4500		-- Lower neutral rev limit to prevent engine damage.
Tune.LimitClutch	= true		-- Will also limit RPMs while the clutch is pressed down.

--Automatic Settings
Tune.AutoShiftMode	= "RPM"												--[[
	[Modes]
		"Speed"		: Shifts based on wheel speed
		"RPM"		: Shifts based on RPM										]]
-- Changed to "RPM" for more consistent power delivery off-road.
Tune.AutoShiftType	= "Rev"												--[[
	[Types]
		"Rev"		: Clutch engages fully once RPM reached			(AC6C V1)
		"DCT"		: Clutch engages after a set time has passed	(AC6.81T)	]]
Tune.AutoShiftVers	= "Old"												--[[
	[Versions]
		"New"		: Shift from Reverse, Neutral, and Drive		(AC6.81T)
		"Old"		: Auto shifts into R or D when stopped.			(AC6.52S2)	]]
Tune.AutoUpThresh	= -200		-- Automatic upshift point 	(relative to peak RPM, positive = Over-rev) - Lowered to keep the engine in its power band.
Tune.AutoDownThresh = 1400		-- Automatic downshift point (relative to peak RPM, positive = Under-rev) - Increased to ensure downshifts happen earlier for better acceleration.

--Automatic: Revmatching
Tune.ShiftThrot		= 100		-- Throttle level when shifting down to revmatch, 0 - 100% - Increased for better rev matching.

--Automatic: DCT
Tune.ShiftUpTime	= 0.05		-- Time required to shift into next gear, from a lower gear to a higher one. Slightly slower for smoother shifts.
Tune.ShiftDnTime	= 0.1		-- Time required to shift into next gear, from a higher gear to a lower one. Slightly slower for smoother shifts.

--Gear Ratios
Tune.FinalDrive		= 8.8		-- Slightly lower final drive for better acceleration and towing capability.
Tune.Ratios			= {
	--[[Reverse]]	3.00		, -- Adjusted reverse gear ratio.
	--[[Neutral]]	0			,
	--[[ 1 ]]		4.696		,
	--[[ 2 ]]		2.985		,
	--[[ 3 ]]		2.146		,
	--[[ 4 ]]		1.769		,
	--[[ 5 ]]		1.520		,
	--[[ 6 ]]		1.275		,
	--[[ 7 ]]		1.000		,
	--[[ 8 ]]		0.854		,
}

Tune.FDMult			= 1			-- Ratio multiplier (keep this at 1 if car is not struggling with torque)

-- Speed Limiter
Tune.SpeedLimit 	= 0	 		-- Maximum speed limit in km/h (0 or less for no limiter) - Off-road vehicles typically don't have a strict speed limiter.
Tune.ReverseSpeed	= 40		-- Maximum reverse speed limit.
Tune.SLimitGradient	= 3			-- Throttle and brake interpolation for smoother speed limiting.
Tune.SLimitBrake	= false		-- If true, this will apply the brake if the car is moving too quickly. Disabled for off-road use.

--[[Brakes]]
Tune.ExitBrake		= true		-- Set to false if you don't want the car to apply the parking brake when exiting

-- ABS
Tune.ABSEnabled		= true		-- Implements the Antilock Braking System
Tune.ABSThreshold	= 5			-- Increased slip threshold for ABS to allow for more controlled braking on loose surfaces.
Tune.ABSGradient	= 10		-- Increased gradient for smoother ABS intervention.
Tune.ABSLimit		= 5			-- Minimum amount of torque at max reduction (in percent) - allowing for some wheel lock-up.

-- Forces
Tune.BrakeForce		= 5000		-- Total brake force in kgf
Tune.BrakeBias		= 0.5		-- Brake bias towards the front, percentage (1 = Front, 0 = Rear, .5 = 50/50)
Tune.PBrakeForce	= 1000		-- Handbrake force in kgf
Tune.PBrakeBias		= 0			-- Handbrake bias towards the front, percentage (1 = Front, 0 = Rear, .5 = 50/50)
Tune.EBrakeForce	= 500		-- Engine braking force at redline in kgf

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