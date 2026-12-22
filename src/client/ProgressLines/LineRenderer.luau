local options = require(script.Parent:WaitForChild("LineConfig"))
local geometry = require(script.Parent:WaitForChild("LineGeometry"))
local renderer = {}
local folder = Instance.new("Folder")
folder.Name = "LocalProgressLines"
folder.Parent = workspace

function renderer.close()
	folder:Destroy()
end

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
	local nearby = route.nearby or {}
	table.clear(nearby)
	route.nearby = nearby
	for _, segment in ipairs(route.parts) do
		local near = geometry.distance(segment,position) <= options.visibility
		if near then table.insert(nearby,segment) elseif segment.near then hide(segment) end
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
		local tipFrame = segment.tipFrame
		if not tipFrame or segment.tipFill~=fill or segment.tipSize~=size then
			tipFrame = segment.frame*CFrame.new(0,options.surface+0.022,-fill+size*0.5)
		end
		local distance = (tipFrame.Position-position).Magnitude
		strength = strength*math.clamp((options.tipRange-distance)/35,0,1)
		if strength > 0 then
			if not segment.tip then
				segment.tip = strip("Edge",route.color:Lerp(Color3.new(1,1,1),0.46))
			end
			if segment.tipFill ~= fill or segment.tipSize ~= size then
				segment.tip.Size = Vector3.new(segment.width*0.92,0.022,size)
				segment.tip.CFrame = tipFrame
				segment.tipFrame = tipFrame
				segment.tipFill, segment.tipSize = fill,size
			end
			local alpha = 1-strength*0.65
			if segment.tip.Transparency ~= alpha then segment.tip.Transparency = alpha end
			return
		end
	end
	if segment.tip and segment.tip.Transparency < 1 then segment.tip.Transparency = 1 end
end

local violet=Color3.fromRGB(175,125,255)
local rose=Color3.fromRGB(255,170,236)
local function shimmer(route)
	local now=os.clock()
	if route.nextTint and now<route.nextTint then return end
	route.nextTint=now+1/30
	local phase=now*(math.pi/4)
	for _,segment in ipairs(route.nearby) do
		if segment.drawn>0 and segment.body then
			local angle=phase-segment.start*0.006
			local hue=0.5+0.5*math.sin(angle)
			local mix=0.17+0.055*math.cos(angle)
			local color=route.color:Lerp(violet:Lerp(rose,hue),mix)
			segment.body.Color=color
		end
	end
end

function renderer.update(route, dt, position, scan)
	if scan then renderer.scan(route,position) end
	if not route.nearby or #route.nearby==0 then
		route.value,route.velocity = route.target,0
		return
	end
	local moving = route.value ~= route.target or route.velocity ~= 0
	local glow=route.source=="SuperPrestige"
	if not moving and not scan and route.lastDraw==route.value then
		if glow and route.value>0 then shimmer(route) end
		return
	end
	if moving then geometry.step(route,dt,options) end
	route.lastDraw=route.value
	for _,segment in ipairs(route.nearby) do
		draw(segment,route,position)
	end
	if glow and route.value>0 then shimmer(route) end
end
return renderer