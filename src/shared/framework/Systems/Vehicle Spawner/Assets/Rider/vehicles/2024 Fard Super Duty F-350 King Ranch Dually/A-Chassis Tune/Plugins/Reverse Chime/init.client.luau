wait(0.15)
local car = script.Parent.Car.Value
local FE = workspace.FilteringEnabled
local handler = car:WaitForChild("RVB_FE")

local rv = car.DriveSeat.RVB

script.Parent.Values.Gear.Changed:connect(function()
	if script.Parent.Values.Gear.Value == -1 then
		rv:Play()
		if FE then handler:FireServer("Play") end
	else
		rv:Stop()
		if FE then handler:FireServer("Stop") end
	end
end)