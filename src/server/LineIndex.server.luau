local shared = game:GetService("ReplicatedStorage")
local http = game:GetService("HttpService")
local rules = require(shared:WaitForChild("PadRules"))
local root = workspace:WaitForChild("Buttons")
local catalog = Instance.new("StringValue")
catalog.Name = "ProgressLineIndex"
local pending = false
local settings = {Earn=true, Requires=true, ForValue=true, For=true}
local function isLine(item)
	return item:IsA("BasePart") and item:GetAttribute("ProgressLineId") ~= nil
end

local function vector(v)
	return {v.X,v.Y,v.Z}
end

local function path(group)
	table.sort(group.parts,function(a,b) return a.order < b.order end)
	local length = 0
	local previous
	for index, segment in ipairs(group.parts) do
		if segment.order ~= index then return false end
		if previous then
			if (previous.b-segment.a).Magnitude > 7 then return false end
			if previous.dir:Dot(segment.dir) > 0.9 then
				local middle = (previous.b+segment.a)*0.5
				previous.b, segment.a = middle,middle
			end
		end
		previous = segment
	end
	for _, segment in ipairs(group.parts) do
		local delta = segment.b-segment.a
		segment.offset = length
		segment.length = delta.Magnitude
		if segment.length < 0.01 then return false end
		segment.dir = delta.Unit
		length = length + segment.length
	end
	group.length = length
	return true
end

local function project(point, group)
	local best, distance = math.huge, 0
	for _, segment in ipairs(group.parts) do
		local delta = point-segment.a
		local x = math.clamp(delta:Dot(segment.dir),0,segment.length)
		local errorSize = (delta-segment.dir*x).Magnitude
		if errorSize < best then
			best, distance = errorSize, segment.offset+x
		end
	end
	return best,distance
end

local function encode(route)
	local nodes = route.nodes
	table.sort(nodes,function(a,b)
		if a.price ~= b.price then return a.price < b.price end
		if a.earn ~= b.earn then return a.earn < b.earn end
		return a.at < b.at
	end)
	local steps, segments = {}, {}
	local farthest = -1
	for _, node in ipairs(nodes) do
		if node.at > farthest then
			farthest = node.at
			local key = string.format("%.17g",node.price)
			if #steps > 0 and steps[#steps][1] == key then
				steps[#steps][2] = node.at
			else
				table.insert(steps,{key,node.at})
			end
		end
	end
	if #steps == 0 then return end
	if route.length-farthest < 3 then steps[#steps][2] = route.length end
	for _, segment in ipairs(route.parts) do
		table.insert(segments,{vector(segment.a),vector(segment.b),segment.width})
	end
	local color = route.color
	return {id=route.id,green=route.currency=="Cash",source=route.source, segments=segments, steps=steps, color={color.R,color.G,color.B}}
end

local function build()
	local groups, buttons, routes, result = {}, {}, {}, {}
	for _, item in ipairs(root:GetDescendants()) do
		if item:IsA("BasePart") then
			if item.Name == "Button" then
				table.insert(buttons,item)
			elseif isLine(item) then
				local world = item:GetAttribute("ProgressWorld")
				local currency = item:GetAttribute("ProgressCurrency")
				local sign = item:GetAttribute("ProgressStartSign")
				local order = item:GetAttribute("ProgressSegment")
				if world and currency and (sign == 1 or sign == -1) and type(order) == "number" then
					local id = tostring(world) .. "/" .. currency
					local group = groups[id]
					if not group then
						group = {id=id, parts={}, nodes={}, currency=currency, color=item:GetAttribute("ProgressColor") or item.Color}
						groups[id] = group
					end
					local cf = item.CFrame
					local center = cf.Position + Vector3.new(0,item.Size.Y*0.5,0)
					local dir = cf.RightVector*(-sign)
					local half = dir*(item.Size.X*0.5)
					table.insert(group.parts,{order=order,a=center-half,b=center+half,dir=dir,width=item.Size.Z})
				end
			end
		end
	end
	for _,group in pairs(groups) do
		if path(group) then table.insert(routes,group) else warn("Invalid progression path",group.id) end
	end
	table.sort(routes,function(a,b) return a.id < b.id end)
	for _, button in ipairs(buttons) do
		local pad = rules.read(button)
		if pad then
			local match, at, best = nil,0,6
			for _,route in ipairs(routes) do
				if route.id == tostring(pad.world).."/"..pad.award then
					local errorSize, distance = project(button.Position,route)
					if errorSize < best then match,at,best = route,distance,errorSize end
				end
			end
			if match then
				local source = (pad.reset or pad.cost > 0) and pad.source or "Cash"
				match.source = match.source or source
				if match.source == source then
					table.insert(match.nodes,{price=math.max(pad.cost,pad.threshold),earn=pad.earn,at=at})
				else
					warn("Unexpected currency",button:GetFullName())
				end
			end
		end
	end
	for _, route in ipairs(routes) do
		local encoded = encode(route)
		if encoded then table.insert(result,encoded) end
	end
	local text = http:JSONEncode(result)
	if catalog.Value ~= text then catalog.Value = text end
end

local function schedule()
	if pending then return end
	pending = true
	task.delay(0.35,function()
		pending = false
		build()
	end)
end

local function changed(item)
	if item:IsA("BasePart") and (item.Name == "Button" or isLine(item)) then
		schedule()
	elseif settings[item.Name] and item:IsA("ValueBase") then
		schedule()
	end
end
root.DescendantAdded:Connect(changed)
root.DescendantRemoving:Connect(changed)
build()
catalog.Parent = shared