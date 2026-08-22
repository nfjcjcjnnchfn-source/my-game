wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor
local carSeat = script.Parent.Parent.Parent.Parent.Parent.Parent.DriveSeat
local ml = script.Parent.Parent.Parent.Parent.Mirror.SS.Motor
local mr = script.Parent.Parent.Parent.Parent.Parent.FR.Mirror.SS.Motor
openable = true
script.Parent.MouseClick:connect(function(p)
	if m.DesiredAngle == 0 then
		if openable == true then
			script.Parent.Parent.Chime:Play()
			m.DesiredAngle = -1
		
			script.Parent.Parent.DoorOpen:Play()
			
			
		end
	elseif m.DesiredAngle == -1 then
		
			m.DesiredAngle = 0
			wait(.2)
			script.Parent.Parent.Chime:Stop()
		while m.CurrentAngle < 0 do wait() end
		script.Parent.Parent.DoorClose:Play()
		
	end
end)
local locked = false
script.Parent.RightMouseClick:connect(function(user)
	if locked == false then
		if user.Name == script.Parent.Parent.Parent.Parent.Parent.Parent.Owner.Value then
			locked = true
			m.DesiredAngle = 0
			openable = false
		wait(.2)
			carSeat.Disabled = true
		script.Parent.Parent.Parent.Parent.Parent.RL.Door.H.ClickDetector.MaxActivationDistance = 0
		script.Parent.Parent.Parent.Parent.Parent.FR.Door.H.ClickDetector.MaxActivationDistance = 0
		script.Parent.Parent.Parent.Parent.Parent.RR.Door.H.ClickDetector.MaxActivationDistance = 0
		ml.DesiredAngle = -1.3
		mr.DesiredAngle = 1.3
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 0
		wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 1
			wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 0
			wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 1
		script.Parent.Parent.DLock:Play()
		else
			wait(.01)
		end
	elseif locked == true then
		if user.Name == script.Parent.Parent.Parent.Parent.Parent.Parent.Owner.Value then
			locked = false
		ml.DesiredAngle = 0
		mr.DesiredAngle = 0
		carSeat.Disabled = false
		script.Parent.Parent.Parent.Parent.Parent.RL.Door.H.ClickDetector.MaxActivationDistance = 12
		script.Parent.Parent.Parent.Parent.Parent.FR.Door.H.ClickDetector.MaxActivationDistance = 12
		script.Parent.Parent.Parent.Parent.Parent.RR.Door.H.ClickDetector.MaxActivationDistance = 12
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 0
			wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 1
			wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 0
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 0
			wait(.1)
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN1.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN2.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN3.Transparency = 1
		script.Parent.Parent.Parent.Parent.Parent.Parent.Body.Lock.LN4.Transparency = 1
			openable = true
			script.Parent.Parent.DLock:Play()
		else 
			wait(.01)
		end
		end
	while m.CurrentAngle < 0 do wait() end
	wait(.01)
	end)
