local car = script.Parent.Car.Value
local _Tune = require(car["A-Chassis Tune"])
local Drive={}
fix = 0
mag2 = 0
scaling = 0
local rpmh = car:WaitForChild("RPM")
local speedh = car:WaitForChild("Speed")
script.Parent.Values.RPM.Changed:connect(function()
	wait()
	local rpm = script.Parent.Values.RPM.Value
	local rpmf = .7 - (rpm*0.00075)
	
	car.Misc.Tach.M.M.CurrentAngle = rpmf
		rpmh:FireServer(rpmf)
end)


script.Parent.Values.Velocity.Changed:connect(function()
	if script.Parent.Values.Velocity.Value.Magnitude < 35 then
		local speedf = 0.00 -(script.Parent.Values.Velocity.Value.Magnitude*0.015)
	car.Misc.Speedo.N.N.CurrentAngle = speedf
	speedh:FireServer(speedf)
	else
		local speedf =  0.00 - (script.Parent.Values.Velocity.Value.Magnitude*0.016)
	car.Misc.Speedo.N.N.CurrentAngle = speedf
	speedh:FireServer(speedf)
	end
end)





