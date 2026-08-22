local car = script.Parent.Car.Value
local brake = script.Parent.Values.Brake
local lastVal = 0
local lastPlay = 0

brake.Changed:Connect(function()
	if (tick() - lastPlay) > 0.5 then
		for i, v in car:GetDescendants() do
			if (brake.Value > lastVal and v.Name == 'Brake_On')
				or (brake.Value < lastVal and v.Name == 'Brake_Off' and car.DriveSeat.AssemblyLinearVelocity.Magnitude < 2) then
				v:Play()
			end
		end
		lastPlay = tick()
	end
	lastVal = brake.Value
end)