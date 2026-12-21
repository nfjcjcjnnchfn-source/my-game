local tracked = {}
local elapsed = 0
local scan = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed = elapsed+dt
	if elapsed < 1/30 then return end
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local position = camera and camera.CFrame.Position
	local refresh = now >= scan
	if refresh then scan = now+0.2 end
	for gradient, state in pairs(tracked) do
		local anchor = state.anchor
		if not gradient.Parent or refresh and not gradient:IsDescendantOf(game) then
			tracked[gradient] = nil
		else
			if refresh and anchor then
				state.visible = position and anchor.Parent and (anchor.Position-position).Magnitude < 140 and select(2,camera:WorldToViewportPoint(anchor.Position))
			end
			if state.visible then
				if now >= state.change then
					state.change = now+math.random(4,8)
					state.target = math.random(40,80)*0.1
				end
				state.period = state.period+(state.target-state.period)*(1-math.exp(-elapsed*1.5))
				gradient.Rotation = (gradient.Rotation+elapsed*360/state.period)%360
			end
		end
	end
	elapsed = 0
end)
return function(gradient,anchor)
	if gradient and gradient:IsA("UIGradient") and not tracked[gradient] then
		tracked[gradient] = {period=5,target=5,change=os.clock()+4,anchor=anchor,visible=not anchor}
	end
end