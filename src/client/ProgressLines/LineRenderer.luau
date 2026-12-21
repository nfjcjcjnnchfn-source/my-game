local options = require(script.Parent:WaitForChild("LineConfig"))
local geometry = require(script.Parent:WaitForChild("LineGeometry"))
local renderer = {}
local folder = Instance.new("Folder")
folder.Name = "LocalProgressLines"
folder.Parent = workspace:WaitForChild("Buttons")

local function strip(name, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 1
	part.Parent = folder
	return part
end

local function hide(segment)
	if segment.body then segment.body.Transparency = 1 end
	if segment.tip then segment.tip.Transparency = 1 end
	segment.drawn = -1
end

function renderer.dispose(route)
	for _, segment in ipairs(route.parts) do
		if segment.body then segment.body:Destroy() end
		if segment.tip then segment.tip:Destroy() end
	end
end

function renderer.scan(route, position)
	route.visible = false
	for _, segment in ipairs(route.parts) do
		local near = geometry.distance(segment,position) <= options.visibility
		if near then route.visible = true elseif segment.near then hide(segment) end
		segment.near = near
	end
end

local function draw(segment,route,position)
	local fill = math.clamp(route.value-segment.start,0,segment.length)
	if fill < 0.01 then
		if segment.drawn > 0 then hide(segment) end
		return
	end
	if fill ~= segment.drawn then
		if not segment.body then segment.body = strip("Fill",route.color) end
		local body = segment.body
		body.Size = Vector3.new(segment.width,options.thickness,fill)
		body.CFrame = segment.frame*CFrame.new(0,options.surface,-fill*0.5)
		body.Transparency = 0
		segment.drawn = fill
	end
	local tail = math.max(0,route.value-segment.start-segment.length)
	local size = math.min(fill,options.tipLength-tail)
	local strength = math.min(1,fill/1.5,(route.length-route.value)/3)
	if size > 0.02 and strength > 0 then
		local tipFrame = segment.frame*CFrame.new(0,options.surface+0.022,-fill+size*0.5)
		local distance = (tipFrame.Position-position).Magnitude
		strength = strength*math.clamp((options.tipRange-distance)/35,0,1)
		if strength > 0 then
			if not segment.tip then
				segment.tip = strip("Edge",route.color:Lerp(Color3.new(1,1,1),0.46))
			end
			if segment.tipFill ~= fill or segment.tipSize ~= size then
				segment.tip.Size = Vector3.new(segment.width*0.92,0.022,size)
				segment.tip.CFrame = tipFrame
				segment.tipFill, segment.tipSize = fill,size
			end
			local alpha = 1-strength*0.65
			if segment.tip.Transparency ~= alpha then segment.tip.Transparency = alpha end
			return
		end
	end
	if segment.tip and segment.tip.Transparency < 1 then segment.tip.Transparency = 1 end
end

function renderer.update(route, dt, position, scan)
	if scan then renderer.scan(route,position) end
	if not route.visible then
		route.value,route.velocity = route.target,0
		return
	end
	local moving = route.value ~= route.target or route.velocity ~= 0
	if not moving and not scan then return end
	if moving then geometry.step(route,dt,options) end
	for _, segment in ipairs(route.parts) do
		if segment.near then draw(segment,route,position) end
	end
end
return renderer