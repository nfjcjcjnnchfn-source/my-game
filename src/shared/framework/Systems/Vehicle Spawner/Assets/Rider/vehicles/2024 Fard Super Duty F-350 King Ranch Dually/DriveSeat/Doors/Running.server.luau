local group = script.Parent.Parent.Parent.Misc

for i,v in pairs(script.Parent:getChildren()) do
	if v:IsA('BoolValue') then
		v.Changed:connect(function()
			if  group.FL.Door.SS.Motor.DesiredAngle + group.RL.Door.SS.Motor.DesiredAngle == 0  then
				group.DA.Pivot.SS.Motor.DesiredAngle = 0
				group.DA.Step.SS.Motor.DesiredAngle = 0
			elseif group.FL.Door.SS.Motor.DesiredAngle or group.RL.Door.SS.Motor.DesiredAngle > 0 then
				group.DA.Pivot.SS.Motor.DesiredAngle = -.75
				group.DA.Step.SS.Motor.DesiredAngle = .75
			end
			if group.FR.Door.SS.Motor.DesiredAngle + group.RR.Door.SS.Motor.DesiredAngle == 0  then
				group.PA.Pivot.SS.Motor.DesiredAngle = 0
				group.PA.Step.SS.Motor.DesiredAngle = 0
			else 
				group.PA.Pivot.SS.Motor.DesiredAngle = -.75
				group.PA.Step.SS.Motor.DesiredAngle = .75
				end 
			if group.FL.Door.SS.Motor.DesiredAngle + group.FR.Door.SS.Motor.DesiredAngle + group.RL.Door.SS.Motor.DesiredAngle + group.RR.Door.SS.Motor.DesiredAngle == 0 then
				script.Parent.Parent.Chime.Playing = false
			else
				script.Parent.Parent.Chime.Playing = true
			end
		end)
	end
end