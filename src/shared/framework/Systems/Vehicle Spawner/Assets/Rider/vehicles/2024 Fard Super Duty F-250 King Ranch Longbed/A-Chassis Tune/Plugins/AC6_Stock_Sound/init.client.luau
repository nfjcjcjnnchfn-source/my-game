--[[you can add the turbo under the script just by typing T and it should work]]
--[[
		___      _______                _     
	   / _ |____/ ___/ /  ___ ____ ___ (_)__ 
	  / __ /___/ /__/ _ \/ _ `(_-<(_-</ (_-<
	 /_/ |_|   \___/_//_/\_,_/___/___/_/___/
 						SecondLogic @ Inspare
]]
local FE = workspace.FilteringEnabled
local car = script.Parent.Car.Value
local _Tune = require(car["A-Chassis Tune"])
local on = 0

script:WaitForChild("Rev")

if not FE then
	for i,v in pairs(car.DriveSeat:GetChildren()) do
		for _,a in pairs(script:GetChildren()) do
			if v.Name==a.Name then v:Stop() wait() v:Destroy() end
		end
	end
	for i,v in pairs(script:GetChildren()) do
		v.Parent=car.DriveSeat
	end
	
	car.DriveSeat.Rev:Play()
	car.DriveSeat.Idle:Play()
	car.DriveSeat.T:Play()
	
	while wait() do
		local _RPM = script.Parent.Values.RPM.Value
		
		if not script.Parent.IsOn.Value then on=math.max(on-.015,0) else on=1 end
		car.DriveSeat.Rev.Pitch = (car.DriveSeat.Rev.SetPitch.Value + car.DriveSeat.Rev.SetRev.Value*_RPM/_Tune.Redline)*on^3.4
		car.DriveSeat.Idle.Pitch = (car.DriveSeat.Idle.SetPitch.Value + car.DriveSeat.Idle.SetRev.Value*_RPM/_Tune.Redline)*on^1
		car.DriveSeat.T.Pitch = (car.DriveSeat.T.SetPitch.Value + car.DriveSeat.T.SetRev.Value*_RPM/_Tune.Redline)*on^3.4
	end
else
	local handler = car.AC6_FE_Sounds
	handler:FireServer("newSound","Rev",car.DriveSeat,script.Rev.SoundId,0,script.Rev.Volume,true)
	handler:FireServer("playSound","Rev")
	handler:FireServer("newSound","Idle",car.DriveSeat,script.Idle.SoundId,0,script.Idle.Volume,true)
	handler:FireServer("playSound","Idle")
	handler:FireServer("newSound","T",car.DriveSeat,script.T.SoundId,0,script.T.Volume,true)
	handler:FireServer("playSound","T")
	local pitch=0
	while wait() do
		local _RPM = script.Parent.Values.RPM.Value
		
		if not script.Parent.IsOn.Value then on=math.max(on-.015,0) else on=1 end
		pitch = (script.Rev.SetPitch.Value + script.Rev.SetRev.Value*_RPM/_Tune.Redline)*on^3.2
		handler:FireServer("updateSound","Rev",script.Rev.SoundId,pitch,script.Rev.Volume)
		pitch = (script.Idle.SetPitch.Value + script.Idle.SetRev.Value*_RPM/_Tune.Redline)*on^1
		handler:FireServer("updateSound","Idle",script.Idle.SoundId,pitch,script.Idle.Volume)
		pitch = (script.T.SetPitch.Value + script.T.SetRev.Value*_RPM/_Tune.Redline)*on^3.2
		handler:FireServer("updateSound","T",script.T.SoundId,pitch,script.T.Volume)
	end
end
