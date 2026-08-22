wait(0.1)
local m = script.Parent.Parent.Parent.SS.Motor

script.Parent.MouseClick:connect(function(p)
	if m.DesiredAngle == 0 then
		m.DesiredAngle = -1.55
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.BedL.Material = "Neon"
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.L1.L.Enabled = true
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.L2.L.Enabled = true
		script.Parent.Parent.DoorOpen:Play()
	else
		m.DesiredAngle = 0
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.BedL.Material = "SmoothPlastic"
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.L1.L.Enabled = false
		script.Parent.Parent.Parent.Parent.Parent.Body.Bedlight.L2.L.Enabled = false
		while m.CurrentAngle < 0 do wait() end
		script.Parent.Parent.DoorClose:Play()
	end
end)

