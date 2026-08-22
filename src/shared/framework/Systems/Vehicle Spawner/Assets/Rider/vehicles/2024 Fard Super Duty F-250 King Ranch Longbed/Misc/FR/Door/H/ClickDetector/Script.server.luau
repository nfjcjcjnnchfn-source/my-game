wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor
local bindable = script.Parent.Parent.Parent.Parent.LightsDoor
local carSeat = script.Parent.Parent.Parent.Parent.Parent.Parent.DriveSeat

script.Parent.MouseClick:connect(function(p)
	if m.DesiredAngle == 0 then
		m.DesiredAngle = 1
		script.Parent.Parent.DoorOpen:Play()
		bindable:Fire(true)
		carSeat.Doors.FR.Value = true
	elseif m.DesiredAngle == 1 then
		m.DesiredAngle = 0
		while m.CurrentAngle > 0 do wait() end
		script.Parent.Parent.DoorClose:Play()
		bindable:Fire(false)
		wait(1)
		carSeat.Doors.FR.Value = false
	end
end)