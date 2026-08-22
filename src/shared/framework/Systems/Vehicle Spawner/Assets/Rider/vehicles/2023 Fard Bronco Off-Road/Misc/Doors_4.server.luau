wait(2)

local doors = {
	script.Parent.HD,
}

for i,v in pairs(doors) do
	v.SS:WaitForChild("Motor")
end

for i,v in pairs(doors) do
	v.Color.CD.MouseClick:connect(function(p)
		--if script.L.Value == false then
			if v.SS.Motor.DesiredAngle == 0 then
				v.SS.Motor.DesiredAngle = math.rad(v.Angle.Value)
			v.Color.DoorOpen:Play()
			else
				v.SS.Motor.DesiredAngle = 0
			while math.abs(v.SS.Motor.CurrentAngle) > 0 do wait() end
				v.Color.DoorClose:Play()
			end
		--end
	end)
end