local motion = {}
local originals = setmetatable({}, {__mode = "k"})
local function remember(node)
	local style = originals[node]
	if not style then
		if node:IsA("UIStroke") then
			style = {opacity = 1-node.Transparency, width = node.Thickness}
		else
			style = {opacity = 1-node.TextTransparency, outline = 1-node.TextStrokeTransparency}
		end
		originals[node] = style
	end
	return {node = node, style = style}
end

function motion.capture(gui)
	local view = {labels = {}, strokes = {}, fade = -1, weight = -1}
	for _, node in ipairs(gui:GetDescendants()) do
		if node:IsA("TextLabel") or node:IsA("TextButton") then
			table.insert(view.labels, remember(node))
		elseif node:IsA("UIStroke") then
			table.insert(view.strokes, remember(node))
		end
	end
	return view
end

function motion.paint(view, fade, weight)
	local opacity = 1 - math.clamp(fade, 0, 1)
	if view.fade ~= fade then
		view.fade = fade
		for _, label in ipairs(view.labels) do
			label.node.TextTransparency = 1 - opacity*label.style.opacity
			if label.style.outline > 0 then
				label.node.TextStrokeTransparency = 1 - opacity*label.style.outline
			end
		end
		for _, stroke in ipairs(view.strokes) do
			stroke.node.Transparency = 1 - opacity*stroke.style.opacity
		end
	end
	local now = os.clock()
	if not view.sample or now >= view.sample or math.abs(weight-view.weight) > 0.05 then
		view.sample = now+0.075
		view.weight = weight
		for _,stroke in ipairs(view.strokes) do
			local parent = stroke.node.Parent
			if parent then
				local width = stroke.style.width
				local height = (parent:IsA("TextLabel") or parent:IsA("TextButton")) and parent.TextBounds.Y or 0
				local target = height > 0 and math.min(width,math.max(0.55,height*0.073)) or width*(1-0.65*weight)
				if math.abs(stroke.node.Thickness-target) > 0.045 then stroke.node.Thickness = target end
			end
		end
	end
end

function motion.track()
	return {value = 0, velocity = 0, hold = 0}
end

function motion.advance(track, pressed, dt)
	dt = math.min(dt, 0.08)
	if pressed then
		track.hold = 0.14
	else
		track.hold = math.max(0, track.hold-dt)
	end
	local goal = track.hold > 0 and 1 or 0
	if track.value == goal and track.velocity == 0 then return goal end
	local speed = goal == 1 and 13 or 12
	local offset = track.value-goal
	local impulse = track.velocity+speed*offset
	local decay = math.exp(-speed*dt)
	local value = goal + (offset+impulse*dt)*decay
	local velocity = (track.velocity-speed*impulse*dt)*decay
	if math.abs(value-goal) < 0.00015 and math.abs(velocity) < 0.002 then
		value, velocity = goal, 0
	end
	track.value = math.clamp(value,0,1)
	track.velocity = velocity
	return track.value
end

motion.player = motion.track()
return motion