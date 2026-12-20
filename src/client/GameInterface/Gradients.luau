local tracked = {}
local elapsed = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed = elapsed + dt
	if elapsed < 1/30 then return end
	local now = os.clock()
	for gradient, state in pairs(tracked) do
		if not gradient.Parent or not gradient:IsDescendantOf(game) then
			tracked[gradient] = nil
		else
			if now >= state.change then
				state.change = now + math.random(4,8)
				state.target = math.random(40,80)*0.1
			end
			state.period = state.period + (state.target-state.period)*(1-math.exp(-elapsed*1.5))
			gradient.Rotation = (gradient.Rotation + elapsed*360/state.period)%360
		end
	end
	elapsed = 0
end)
return function(gradient)
	if gradient and gradient:IsA("UIGradient") then
		tracked[gradient] = {period = 5, target = 5, change = os.clock()+4}
	end
end
