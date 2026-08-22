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
	-- Remove old sounds
	for i,v in pairs(car.DriveSeat:GetChildren()) do
		for _,a in pairs(script:GetChildren()) do
			if v.Name == a.Name then
				v:Stop()
				wait()
				v:Destroy()
			end
		end
	end

	-- Add new sounds
	for i,v in pairs(script:GetChildren()) do
		v.Parent = car.DriveSeat
	end

	car.DriveSeat.Rev:Play()
	car.DriveSeat.Idle:Play()
	car.DriveSeat.T:Play()

	local seat = car.DriveSeat

	-- Stop sounds when player leaves seat
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not seat.Occupant then
			seat.Rev:Stop()
			seat.Idle:Stop()
			seat.T:Stop()
		end
	end)

	while wait() do
		local _RPM = script.Parent.Values.RPM.Value
		if not script.Parent.IsOn.Value then
			on = math.max(on - 0.015, 0)
		else
			on = 1
		end
		seat.Rev.Pitch = (seat.Rev.SetPitch.Value + seat.Rev.SetRev.Value * _RPM / _Tune.Redline) * on^3.4
		seat.Idle.Pitch = (seat.Idle.SetPitch.Value + seat.Idle.SetRev.Value * _RPM / _Tune.Redline) * on^1
		seat.T.Pitch = (seat.T.SetPitch.Value + seat.T.SetRev.Value * _RPM / _Tune.Redline) * on^3.4
	end

else
	local handler = car.AC6_FE_Sounds
	local seat = car.DriveSeat

	handler:FireServer("newSound", "Rev", seat, script.Rev.SoundId, 0, script.Rev.Volume, true)
	handler:FireServer("playSound", "Rev")
	handler:FireServer("newSound", "Idle", seat, script.Idle.SoundId, 0, script.Idle.Volume, true)
	handler:FireServer("playSound", "Idle")
	handler:FireServer("newSound", "T", seat, script.T.SoundId, 0, script.T.Volume, true)
	handler:FireServer("playSound", "T")

	-- Stop sounds when player leaves seat
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not seat.Occupant then
			handler:FireServer("stopSound", "Rev")
			handler:FireServer("stopSound", "Idle")
			handler:FireServer("stopSound", "T")
		end
	end)

	local pitch = 0
	while wait() do
		local _RPM = script.Parent.Values.RPM.Value
		if not script.Parent.IsOn.Value then
			on = math.max(on - 0.015, 0)
		else
			on = 1
		end

		pitch = (script.Rev.SetPitch.Value + script.Rev.SetRev.Value * _RPM / _Tune.Redline) * on^3.2
		handler:FireServer("updateSound", "Rev", script.Rev.SoundId, pitch, script.Rev.Volume)

		pitch = (script.Idle.SetPitch.Value + script.Idle.SetRev.Value * _RPM / _Tune.Redline) * on^1
		handler:FireServer("updateSound", "Idle", script.Idle.SoundId, pitch, script.Idle.Volume)

		pitch = (script.T.SetPitch.Value + script.T.SetRev.Value * _RPM / _Tune.Redline) * on^3.2
		handler:FireServer("updateSound", "T", script.T.SoundId, pitch, script.T.Volume)
	end
end
