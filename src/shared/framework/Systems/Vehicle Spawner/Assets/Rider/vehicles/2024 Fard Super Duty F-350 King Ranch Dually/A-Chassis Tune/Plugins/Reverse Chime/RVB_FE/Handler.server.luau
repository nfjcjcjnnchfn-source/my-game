local car = script.Parent.Parent
local F = {}

local a = script.Parent.RVB:Clone()
a.Parent = car.DriveSeat

F.Play = function()
	a:Play()
end

F.Stop = function()
	a:Stop()
end