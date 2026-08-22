wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor
local carSeat = script.Parent.Parent.Parent.Parent.Parent.Parent.DriveSeat

script.Parent.MouseClick:connect(function(p)
if m.DesiredAngle == 0 then
		m.DesiredAngle = -1
		script.Parent.Parent.DoorOpen:Play()
		
	else
		
		m.DesiredAngle = 0
		end
	while m.CurrentAngle < 0 do wait() end
	script.Parent.Parent.DoorClose:Play()

end)