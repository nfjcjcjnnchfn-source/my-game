wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor
local bindable = script.Parent.Parent.Parent.LightsDoor

script.Parent.MouseClick:connect(function(p)
	if m.DesiredAngle == 0 then
		m.DesiredAngle = -1
		script.Parent.Parent.DoorOpen:Play()
		bindable:Fire(true)
	elseif m.DesiredAngle == -1 then
		m.DesiredAngle = 0
		while m.CurrentAngle > 0 do wait() end
		script.Parent.Parent.DoorClose:Play()
		bindable:Fire(false)
	end
end)