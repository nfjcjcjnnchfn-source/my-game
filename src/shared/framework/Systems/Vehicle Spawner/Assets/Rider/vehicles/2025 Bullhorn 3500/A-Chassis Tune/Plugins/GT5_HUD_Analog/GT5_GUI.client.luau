--[[

		 __________
		/	______/	Car Parts & Tuning
	   /   /_____ _______ _______ _______ ___ __ ___  __ _____
	  /	  ______//		// 		//__  __//  /  //   \/ // ___/
	 /	 /		/	/  //	/  /   / /	/  /  // /\   // ___/
	/___/	   /______//___\__\	  /_/  /_____//_/  \_//____/
	
	https://discord.gg/KS5Jnwt
	
	GT5 Analog HUD
		SW_TK

]]

----- Settings -----

local UNITS = "MPH"					--Units initially used by the speedometer (MPH or KMH). Can be toggled by clicking on speedometer.
local KEYBIND = Enum.KeyCode.V		--Keybind to hide HUD

----- Variables -----

local Car = script.Parent.Parent.Car.Value
local _Tune = require(Car["A-Chassis Tune"])
local Values = script.Parent.Parent.Values

local UIS = game:GetService("UserInputService")

local Udim2New = UDim2.new
local Color3New = Color3.new
local Vector2New = Vector2.new
local MathMax = math.max
local MathMin = math.min
local MathCeil = math.ceil
local MathFloor = math.floor
local MathAtan2 = math.atan2
local MathDeg = math.deg
local MathAbs = math.abs
local MathPow = math.pow

local BG = script.Parent.BG
local BL = script.Parent.Bottom_Left
local BR = script.Parent.Bottom_Right

----- Setup -----

Car.DriveSeat.HeadsUpDisplay = false

--Tires
local Tire_System
for _,Descendant in ipairs(script.Parent.Parent:GetDescendants()) do
	if Descendant.Name == "WearData" and Descendant:IsA("Folder") then
		Tire_System = Descendant.Parent
		Tire_System.Visible = false
	end
end

--RPM
local Redline = _Tune["Redline"]
local RPM_ID = {
	["9000"] = 8773690409;	--9,000
	["12000"] = 8773694669;	--12,000
	["18000"] = 8773697421;	--18,000
}
local RPM_S = 9000
if Redline > 12000 then
	RPM_S = 18000
elseif Redline > 9000 then
	RPM_S = 12000
end
BG.Gauges.Tach_BG.Image = "rbxassetid://"..RPM_ID[tostring(RPM_S)]
BG.Gauges.Clip.Red_Zone.UIGradient.Rotation =  290 + (22 * (_Tune.PeakRPM - _Tune.Redline)/1000) 


--Speedometer
local Drive={}
if _Tune.Config == "FWD" or _Tune.Config == "AWD" then
	if Car.Wheels:FindFirstChild("FL")~= nil then
		table.insert(Drive,Car.Wheels.FL)
	end
	if Car.Wheels:FindFirstChild("FR")~= nil then
		table.insert(Drive,Car.Wheels.FR)
	end
	if Car.Wheels:FindFirstChild("F")~= nil then
		table.insert(Drive,Car.Wheels.F)
	end
end
if _Tune.Config == "RWD" or _Tune.Config == "AWD" then
	if Car.Wheels:FindFirstChild("RL")~= nil then
		table.insert(Drive,Car.Wheels.RL)
	end
	if Car.Wheels:FindFirstChild("RR")~= nil then
		table.insert(Drive,Car.Wheels.RR)
	end
	if Car.Wheels:FindFirstChild("R")~= nil then
		table.insert(Drive,Car.Wheels.R)
	end
end
local wDia = 0
for i,v in pairs(Drive) do
	if v.Size.x>wDia then wDia = v.Size.x end
end

local Speedo_Scaling = {
	["MPH"] = (10/12) * (60/88);
	["KMH"] = (10/12) * 1.09728;
}

local Current_Units = Speedo_Scaling[UNITS]
local SPD_S = 160

local function SelectSpeedo()

	--Estimate max speed in current units
	local MaxSpeed = MathCeil(Current_Units * wDia * math.pi * Redline / 60 / _Tune.Ratios[#_Tune.Ratios] / _Tune.FinalDrive / _Tune.FDMult)

	--Select correct gauge
	if MaxSpeed > 400 then
		SPD_S = 480

	elseif MaxSpeed > 320 then
		SPD_S = 400

	elseif MaxSpeed > 240 then
		SPD_S = 320

	elseif MaxSpeed > 160 then
		SPD_S = 240
	end

	--Gauge IDs
	local Speedo_ID = {
		["160"] = 8773393773;
		["240"] = 8773413026;
		["320"] = 8773420513;
		["400"] = 8773428612;
		["480"] = 8773429976;
	}

	--Set gauge
	BG.Gauges.Speedo_BG.Image = "rbxassetid://"..Speedo_ID[tostring(SPD_S)]
end
SelectSpeedo()

--Digital Speedometer
if UNITS == "MPH" then
	UNITS = true
	BG.Center.DigitalSpeedo.Units.ImageRectOffset = Vector2New(0,16)
else
	UNITS = false
	BG.Center.DigitalSpeedo.Units.ImageRectOffset = Vector2New(0,0)
end

----- Events -----

--Tires
if Tire_System ~= nil then
	for _,Tire in ipairs(BL.Tires:GetChildren()) do
		local Image = Tire_System.Tires[Tire.Name].First.Second.Image
		Image:GetPropertyChangedSignal("ImageColor3"):Connect(function()
			local Stress = -Image.ImageColor3.G+1
			local Wear = Image.Parent.Position.Y.Scale
			
			local RLR = Image.ImageColor3.R*74
			local RLG =	Image.ImageColor3.R*(191/1.7)
			local RLB = Image.ImageColor3.R*(255/1.7)


			Tire.ImageColor3 = Color3.fromRGB(181+math.floor(RLR), 191-math.floor(RLG), 255-RLB)
			Tire.Fill.BackgroundColor3 = Color3.fromRGB(181+math.floor(RLR), 191-math.floor(RLG), 255-RLB)
			Tire.Fill.Size = Udim2New(0.7, 0, 0.8 * Wear, 0)
		end)
	end
end

--Toggle Speedometer Units
BG.Center.DigitalSpeedo.Toggle.MouseButton1Click:Connect(function()
	UNITS = not UNITS
	if UNITS == true then
		Current_Units = Speedo_Scaling["MPH"]
		BG.Center.DigitalSpeedo.Units.ImageRectOffset = Vector2New(0,16)
		SelectSpeedo()
	else
		Current_Units = Speedo_Scaling["KMH"]
		BG.Center.DigitalSpeedo.Units.ImageRectOffset = Vector2New(0,0)
		SelectSpeedo()
	end
end)

local Prev_Angle = 0
local Prev_Force = 0
Values.Velocity.Changed:Connect(function(Value)
	--Speedometer
	local Speed = Value.Magnitude * Current_Units
	BG.Gauges.Speedo.Rotation = 70 + 200 / SPD_S * Speed

	--Digital Speedometer
	Speed = MathFloor(Speed + 0.5)
	local Split = {
		Speed % 10;
		MathFloor(Speed / 10 % 10);
		MathFloor(Speed / 10 / 10 % 10);
	}

	BG.Center.DigitalSpeedo.One.ImageRectOffset = Vector2New(Split[1] * 36.4, 0)
	BG.Center.DigitalSpeedo.Ten.ImageRectOffset = Vector2New(Split[2] * 36.4, 0)
	BG.Center.DigitalSpeedo.Hun.ImageRectOffset = Vector2New(Split[3] * 36.4, 0)

	--G-Force Meter		(Revised, as close as I could get it)
	local Angle = MathAtan2(Value.Z, Value.X)
	local GForce = MathDeg(Angle - Prev_Angle) / 3 * MathPow(Value.Magnitude * Speedo_Scaling["KMH"] / 35.30394, 1.075)

	GForce = MathMin(GForce,2)
	GForce = MathMax(GForce,-2)

	--Prevent spiking
	if MathAbs(GForce - Prev_Force) > 0.5 then
		local GFCache = GForce
		GForce = Prev_Force
		Prev_Force = GFCache

		--Negligible G forces at low speeds
	elseif Speed < 5 then
		GForce = 0
	end

	BG.GForce.Size = Udim2New(-GForce * 0.09, 0, 0.036, 0)
	Prev_Angle = Angle
	Prev_Force = GForce
end)

--Throttle
Values.Throttle.Changed:Connect(function(Value)
	BG.Center.Input.ThrotClip.Position = Udim2New(0.5,0,1 - Value,0)
	BG.Center.Input.ThrotClip.Throt.Position = Udim2New(0.6,0,-1 + Value,0)
end)

--Brake
Values.Brake.Changed:Connect(function(Value)
	BG.Center.Input.BrakeClip.Position = Udim2New(0,0,1 - Value,0)
	BG.Center.Input.BrakeClip.Brake.Position = Udim2New(0,0,-1 + Value,0)
end)


--RPM
Values.RPM.Changed:Connect(function(Value)
	BG.Gauges.Tach.Rotation = 90 + 200 / RPM_S * Value

	if Value > _Tune["PeakRPM"] then
		BG.Center.RPML.Visible = true
	else
		BG.Center.RPML.Visible = false
	end
end)

--Boost
if _Tune.Turbochargers ~= 0 or _Tune.Superchargers ~= 0 then
	Values.Boost.Changed:Connect(function(Value)
		local TBoost = _Tune.Turbochargers * _Tune.T_Boost
		local SBoost = _Tune.Superchargers * _Tune.S_Boost
		BR.Boost.ClipFrame.RotationFrame.BoostMeter.UIGradient.Rotation = -90 + 180 * MathMin(1,Value/(TBoost + SBoost))
	end)
end

--Gear
Values.Gear.Changed:Connect(function(Value)
	Value = Value + 1
	BG.Center.Gear.ImageRectOffset = Vector2New(35.8 * Value,0)
end)

--PBrake
BG.PBrake.Visible = Values.PBrake.Value
Values.PBrake.Changed:Connect(function(Value)
	BG.PBrake.Visible = Value
end)

UIS.InputBegan:Connect(function(Input, GP)
	if not GP and Input.KeyCode == KEYBIND then
		script.Parent.Visible = not script.Parent.Visible
	end
end)