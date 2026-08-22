local button = script.Parent

button.MouseClick:Connect(function()
	
	if script.Parent.Parent.Motor.DesiredAngle == 0 then
		script.Parent.Parent.Motor.DesiredAngle = 1.7
	else
		script.Parent.Parent.Motor.DesiredAngle = 0
	end
	
end)