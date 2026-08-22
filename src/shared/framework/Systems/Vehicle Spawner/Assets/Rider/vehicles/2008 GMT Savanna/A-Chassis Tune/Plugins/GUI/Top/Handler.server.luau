local F = {}
local DriveSeat = script.Parent.Parent:WaitForChild("DriveSeat")
local car = DriveSeat.Parent
local cam = script.Parent.Parent

local body = cam.Body
local mic = cam.Misc

F.TG1 = function(value)
	if  value == true then
		mic.TG.SS.Motor.DesiredAngle = 1.55
		body.Bedlight.BedL.Material = "Neon"
		body.Bedlight.L1.L.Enabled = true
		body.Bedlight.L2.L.Enabled = true
	elseif value == false  then
		mic.TG.SS.Motor.DesiredAngle = 0
		body.Bedlight.BedL.Material = "SmoothPlastic"
		body.Bedlight.L1.L.Enabled = false
		body.Bedlight.L2.L.Enabled = false
		
	end
end

F.SR1 = function(value)
	if  value == true then
		mic.SR2.SS.Motor.DesiredAngle = -0
		mic.SR1.SS.Motor.DesiredAngle = .2
		wait(.5)
		
		mic.SR2.Sunroof.Transparency = 1
	elseif value == false  then
		mic.SR1.SS.Motor.DesiredAngle = 0
		mic.SR2.Sunroof.Transparency = .2
		mic.SR2.SS.Motor.DesiredAngle = 0
	end
end
F.SR2 = function(value)
	if  value == true then
		mic.SR2.SS.Motor.DesiredAngle = -.1
	elseif value == false  then
	
		mic.SR2.SS.Motor.DesiredAngle = 0
	end
end

F.RG = function(value)
	if  value == true then
		mic.RG.SS.Motor.DesiredAngle = .6
		wait(1)
		mic.RG.Window.Transparency = 1
	elseif value == false  then
		mic.RG.Window.Transparency = .2
		mic.RG.SS.Motor.DesiredAngle = 0
	end
end



F.MF = function(value)
	if  value == true then
		mic.FL.Mirror.SS.Motor.DesiredAngle = -1.3
		mic.FR.Mirror.SS.Motor.DesiredAngle = 1.3
	elseif value == false  then
		mic.FL.Mirror.SS.Motor.DesiredAngle = 0
		mic.FR.Mirror.SS.Motor.DesiredAngle = 0

	end
end

F.FF = function(value)
	if  value == true then
		mic.FL.Flip.SS.Motor.DesiredAngle = 1.6
		mic.FR.Flip.SS.Motor.DesiredAngle = -1.6
	elseif value == false  then
		mic.FL.Flip.SS.Motor.DesiredAngle = 0
		mic.FR.Flip.SS.Motor.DesiredAngle = 0

	end
end

F.FL = function(value)
	if  value == true then
		mic.FL.Window.SS.Motor.DesiredAngle = .37
		wait(.7)
		mic.FL.Window.Window.Transparency = 1
	elseif value == false  then
		mic.FL.Window.Window.Transparency = .2
		mic.FL.Window.SS.Motor.DesiredAngle = 0

	end
end

F.FR = function(value)
	if  value == true then
		mic.FR.Window.SS.Motor.DesiredAngle = -.37
		wait(.7)
		mic.FR.Window.Window.Transparency = 1
	elseif value == false  then
		mic.FR.Window.Window.Transparency = .2
		mic.FR.Window.SS.Motor.DesiredAngle = 0

	end
end



F.RL = function(value)
	if  value == true then
		mic.RL.Window.SS.Motor.DesiredAngle = .37
		wait(.7)
		mic.RL.Window.Window.Transparency = 1
	elseif value == false  then
		mic.RL.Window.Window.Transparency = .2
		mic.RL.Window.SS.Motor.DesiredAngle = 0

	end
end

F.RR = function(value)
	if  value == true then
		mic.RR.Window.SS.Motor.DesiredAngle = -.37
		wait(.7)
		mic.RR.Window.Window.Transparency = 1
	elseif value == false  then
		mic.RR.Window.Window.Transparency = .2
		mic.RR.Window.SS.Motor.DesiredAngle = 0

	end
end



F.on = function(value)
	if  value == true then
		
		
		body.Radio.S.Background.Visible = true
		body.Running.L.Material = "Neon"
		body.Running.L2.Material = "Neon"
	
		body.Running.R.Material = "Neon"
		body.Running.Rear.Material = "Neon"
		body.Running.T.Transparency = 0
		mic.FL.Flip.P.Transparency = 0
		mic.FR.Flip.P.Transparency = 0
		body.Black.Transparency = 1
DriveSeat.Chime:Play()
	elseif value == false  then
		body.Radio.S.Background.Visible = false
		body.Black.Transparency = 0
		body.Running.L.Material = "SmoothPlastic"
		body.Running.L2.Material = "SmoothPlastic"
		body.Running.R.Material = "SmoothPlastic"
		body.Running.Rear.Material = "SmoothPlastic"
	
		body.Running.T.Transparency = 1
		mic.FL.Flip.P.Transparency = 1
		mic.FR.Flip.P.Transparency = 1
		DriveSeat.Chime:Stop()
	end
end



script.Parent.OnServerEvent:connect(function(pl,Fnc,...)
	F[Fnc](...)
end)

F.start = function(value)
	if  value == true then

		DriveSeat.Chime:Stop()
		body.Radio.S.Background.Visible = false
		body.Black.Transparency = 0
		body.Running.L.Material = "SmoothPlastic"
		body.Running.L2.Material = "SmoothPlastic"
		body.Running.R.Material = "SmoothPlastic"
		body.Running.Rear.Material = "SmoothPlastic"
		
		body.Running.T.Transparency = 1
		mic.FL.Flip.P.Transparency = 1
		mic.FR.Flip.P.Transparency = 1
		DriveSeat.Audio.Volume = 0
		wait(2)
		body.Radio.S.Background.Visible = true
		body.Black.Transparency = 1
		body.Running.L.Material = "Neon"
		body.Running.L2.Material = "Neon"
		body.Running.R.Material = "Neon"
		body.Running.Rear.Material = "Neon"
	
		body.Running.T.Transparency = 0
		mic.FL.Flip.P.Transparency = 0
		mic.FR.Flip.P.Transparency = 0
		DriveSeat.Chime:Play()
		DriveSeat.Audio.Volume = 3
	elseif value == false  then

	wait(.01)
	end
end