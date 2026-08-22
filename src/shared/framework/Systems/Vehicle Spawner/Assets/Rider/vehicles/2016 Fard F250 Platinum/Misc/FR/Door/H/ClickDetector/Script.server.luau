wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor
local carSeat = script.Parent.Parent.Parent.Parent.Parent.Parent.DriveSeat

script.Parent.MouseClick:connect(function(p)
if m.DesiredAngle == 0 then
		m.DesiredAngle = 1
		script.Parent.Parent.DoorOpen:Play()
		script.Parent.Parent.Chime:Play()
		

else
	
			m.DesiredAngle = 0
		script.Parent.Parent.Chime:Stop()
			
	
		end
	while m.CurrentAngle > 0 do wait() end
	script.Parent.Parent.DoorClose:Play()
	
end)