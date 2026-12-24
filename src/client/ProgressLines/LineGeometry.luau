local geometry = {}

local function vector(components)
	return Vector3.new(components[1],components[2],components[3])
end

local colors={
	MegaPrestige=Color3.fromRGB(255,69,69),
	SuperPrestige=Color3.fromRGB(235,154,26),
	UltraPrestige=Color3.fromRGB(217,77,255)
}

function geometry.decode(data)
	local route = {
		green=data.green,world=data.id:match("^(%d+)"),source = data.source, color = colors[data.id:match("/([^/]+)$")] or Color3.new(data.color[1],data.color[2],data.color[3]),
		length = 0, value = 0, velocity = 0, target = 0, steps = {}, parts = {}
	}
	for i, raw in ipairs(data.segments) do
		local a,b = vector(raw[1]),vector(raw[2])
		local length = (b-a).Magnitude
		assert(length>0.001 and length<math.huge,"Invalid line segment")
		local frame = CFrame.lookAt(a,b)
		route.parts[i] = {start=route.length, length=length, frame=frame, width=raw[3], drawn=-1}
		route.length = route.length+length
	end
	for i, step in ipairs(data.steps) do
		local price = tonumber(step[1])
		assert(price and price>=0 and price<math.huge and (i==1 or price>route.steps[i-1].price),"Invalid price")
		route.steps[i] = {price=price, at=math.clamp(step[2],0,route.length)}
	end
	return route
end

function geometry.target(route, balance)
	local steps = route.steps
	local low, high = 1,#steps
	while low <= high do
		local mid = math.floor((low+high)*0.5)
		if steps[mid].price <= balance then low = mid+1 else high = mid-1 end
	end
	local before, after = steps[high],steps[low]
	local at, price = before and before.at or 0, before and before.price or 0
	if not after then return at end
	local fraction = math.clamp((balance-price)/(after.price-price),0,1)
	return at+(after.at-at)*fraction
end

function geometry.step(route, dt, options)
	local delta = route.target-route.value
	if math.abs(delta) < 0.0001 then
		route.value,route.velocity = route.target,0
		return
	end
	local rate = delta > 0 and options.rise or options.recede
	local speed = math.clamp(route.velocity/delta,0,rate)
	local decay = math.exp(-rate*dt)
	local residual = (1+(rate-speed)*dt)*decay
	route.value = route.target-delta*math.clamp(residual,0,1)
	route.velocity = delta*(speed+rate*(rate-speed)*dt)*decay
end

function geometry.distance(segment, position)
	local p = segment.frame:PointToObjectSpace(position)
	local z = p.Z-math.clamp(p.Z,-segment.length,0)
	return math.sqrt(p.X*p.X+p.Y*p.Y+z*z)
end
return geometry