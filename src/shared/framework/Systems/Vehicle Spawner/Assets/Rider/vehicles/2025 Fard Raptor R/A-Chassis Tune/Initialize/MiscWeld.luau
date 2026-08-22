--[[    
       ___  _____
      / _ |/ ___/    	Avxnturador       	| Novena                            midmm5        |
     / __ / /__        	LuaInt             	| Novena                            
    /_/ |_\___/         Detomiks        	| Base Chassis

                    Version 1.7
                    
	*Credit to VanillaEdge for this MiscWeld refresh.
                    
--]]
local MiscWeld = {}

-- Create weld between two parts and optional motor setup
function MakeWeld(part1, part2, weldType, motorSpeed ) 
    if weldType == nil then weldType = "Weld" end
    local weld = Instance.new(weldType, part1) 
    weld.Part0 = part1
    weld.Part1 = part2
    weld.C0 = part1.CFrame:inverse() * part1.CFrame 
    weld.C1 = part2.CFrame:inverse() * part1.CFrame 
    if weldType == "Motor" and motorSpeed ~= nil then 
        weld.MaxVelocity = motorSpeed 
    end 
    return weld
end

-- Welds all parts within an instance to a target part
function ModelWeld(model, target) 
    if model:IsA("BasePart") then 
        MakeWeld(target, model, "Weld") 
    end 
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") then
            MakeWeld(part, target)
        end
    end
end

car = script.Parent.Parent.Parent
misc = car:WaitForChild("Misc")

---------------------------

--[[
    Usage Guide:
    Main anchor point is the DriveSeat <car.DriveSeat>
    
    1. MakeWeld: Connects two parts with a weld. Use for simple connections.
        - Syntax: MakeWeld(part1, part2, [weldType], [motorSpeed])
        - Example: MakeWeld(car.DriveSeat, misc.PassengerSeat) -- Default weld
                   MakeWeld(car.DriveSeat, misc.SteeringWheel, "Motor", 0.2) -- Motor with speed
    
    2. ModelWeld: Welds an entire model to a target part
        - Syntax: ModelWeld(model, targetPart)
        - Example: ModelWeld(misc.FrontBumper, car.DriveSeat)
    
    3. FolderWeld: Welds all parts within a folder to a target part
        - Syntax: FolderWeld(folder, targetPart)
        - Example: FolderWeld(misc.Accessories, car.DriveSeat)
       
]]

--[[Weld stuff below here]]

-- This is the default character offset for the driveseat
car.DriveSeat.ChildAdded:connect(function(child)
    if child.Name=="SeatWeld" and child:IsA("Weld") and game.Players:GetPlayerFromCharacter(child.Part1.Parent)~=nil then
        child.C0=CFrame.new(0,-.5,0)*CFrame.fromEulerAnglesXYZ(-(math.pi/2),0,0)*CFrame.Angles(math.rad(13),0,0)
    end
end)

--gauges
MakeWeld(car.Misc.Tach.M,car.DriveSeat,"Motor").Name="M"
ModelWeld(misc.Tach.Parts,misc.Tach.M)

MakeWeld(car.Misc.Speedo.N,car.DriveSeat,"Motor").Name="N"
ModelWeld(misc.Speedo.Parts,misc.Speedo.N)

MakeWeld(car.Misc.Boost.O,car.DriveSeat,"Motor").Name="O"
ModelWeld(misc.Boost.Parts,misc.Boost.O)

--wipers
MakeWeld(misc.Wiper.H1,car.DriveSeat)
MakeWeld(misc.Wiper.H2,car.DriveSeat)
ModelWeld(misc.Wiper.Parts1,misc.Wiper.H1)
ModelWeld(misc.Wiper.Parts2,misc.Wiper.H2)

--wipers
MakeWeld(misc.Wiper.H1,car.DriveSeat)
MakeWeld(misc.Wiper.H2,car.DriveSeat)
ModelWeld(misc.Wiper.Parts1,misc.Wiper.H1)
ModelWeld(misc.Wiper.Parts2,misc.Wiper.H2)

--exhaust
MakeWeld(car.Misc.Exhaust.Hinge,car.DriveSeat,"Motor").Name="Vib"
ModelWeld(misc.Exhaust.Parts,misc.Exhaust.Hinge)

--driver animations
local INT_PCK = nil
for i,v in pairs(misc:GetDescendants()) do
	if v:IsA("ObjectValue") and v.Name == "INTERIOR_PACK" then INT_PCK = v.Value end
end
if INT_PCK then

	if INT_PCK:FindFirstChild("Handbrake") then
		local HB = INT_PCK.Handbrake
		MakeWeld(HB.W,car.DriveSeat,"Motor",0.1)
		ModelWeld(HB.Parts,HB.W)
		ModelWeld(HB.Misc,car.DriveSeat)
	end

	if INT_PCK:FindFirstChild("Paddle_Shifter") then
		local PS = INT_PCK.Paddle_Shifter
		MakeWeld(PS.L,car.DriveSeat,"Motor",0.1)
		ModelWeld(PS.Left,PS.L)
		MakeWeld(PS.R,car.DriveSeat,"Motor",0.1)
		ModelWeld(PS.Right,PS.R)
	end

	if INT_PCK:FindFirstChild("Pedals") then
		local PD = INT_PCK.Pedals
		MakeWeld(PD.B,car.DriveSeat,"Motor",0.1)
		ModelWeld(PD.Brake,PD.B)
		MakeWeld(PD.C,car.DriveSeat,"Motor",0.1)
		ModelWeld(PD.Clutch,PD.C)
		MakeWeld(PD.T,car.DriveSeat,"Motor",0.1)
		ModelWeld(PD.Throttle,PD.T)
	end

	if INT_PCK:FindFirstChild("Shifter") then
		local SH = INT_PCK.Shifter
		MakeWeld(SH.Hinge,car.DriveSeat,"Weld")
		MakeWeld(SH.W1,SH.Hinge,"Motor",0.05)
		MakeWeld(SH.W2,SH.W1,"Motor",0.05)
		ModelWeld(SH.Parts,SH.W2)
		ModelWeld(SH.Misc,car.DriveSeat)
	end

	if INT_PCK:FindFirstChild("Steering_Wheel") then
		local SW = INT_PCK.Steering_Wheel
		MakeWeld(SW.W,car.DriveSeat,"Motor",0.5)
		ModelWeld(SW.Parts,SW.W)
	end

end
---------------------------
return MiscWeld