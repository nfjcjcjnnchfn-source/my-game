wait(2)

local doors = {
	script.Parent.FL,
	script.Parent.FR,
}

for i,v in pairs(doors) do
	v.SS:WaitForChild("Motor")
end

for i,v in pairs(doors) do
	v.H.CD.MouseClick:connect(function(p)
		--if script.L.Value == false then
			if v.SS.Motor.DesiredAngle == 0 then
				v.SS.Motor.DesiredAngle = math.rad(v.Angle.Value)
			v.H.DoorOpen:Play()
			v.Doorlight.Material = "Neon"
			v.Doorlight.SpotLight.Enabled = true
			else
				v.SS.Motor.DesiredAngle = 0
			while math.abs(v.SS.Motor.CurrentAngle) > 0 do wait() end
			v.Doorlight.SpotLight.Enabled = false
			v.Doorlight.Material = "SmoothPlastic"
				v.H.DoorClose:Play()
			end
		--end
	end)
end