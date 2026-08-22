wait(1)
local status = "Up"
local debounce = false

script.Parent.BedEvent.OnServerEvent:Connect(function(p, var)
	if var == "Down" and status == "Up" and debounce == false then
		debounce = true
		script.Parent.Parent.Clicker.Anchored = true
		script.Parent.BedMotor.DesiredAngle = 0.2
		local num = 0
		while num < 12 do
			num = num + 0.1
			script.Parent["BedWeld"].C1 = CFrame.new(-num, 0, 0)
			wait()
		end
		--script.Parent.Parent.Clicker.Anchored = false
		debounce = false
		status = "Down"
		
	elseif var == "Up" and status == "Down" and debounce == false then
		debounce = true
		script.Parent.Parent.Clicker.Anchored = true
		script.Parent.BedMotor.DesiredAngle = 0
		local num = 12
		while num > 0 do
			num = num - 0.1
			script.Parent["BedWeld"].C1 = CFrame.new(-num, 0, 0)
			wait()
		end
		script.Parent.Parent.Clicker.Anchored = false
		debounce = false
		status = "Up"
	end
end)