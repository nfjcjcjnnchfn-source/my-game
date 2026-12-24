local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage")
local http = game:GetService("HttpService")
local run = game:GetService("RunService")
local options = require(script.Parent:WaitForChild("LineConfig"))
local geometry = require(script.Parent:WaitForChild("LineGeometry"))
local renderer = require(script.Parent:WaitForChild("LineRenderer"))
local decimal = require(shared:WaitForChild("AscensionDecimal"))
local balance=require(shared:WaitForChild("AscensionBalance"))
local index = shared:WaitForChild("ProgressLineIndex")
local routes, sources, bindings, links = {}, {}, {}, {}
local data, lastPosition
local dirty, scanAge, auditAge = true, math.huge, math.huge

local function invalidate()
	dirty = true
end

local function release()
	for _, link in ipairs(bindings) do link:Disconnect() end
	table.clear(bindings)
end

local function connect(signal, callback)
	table.insert(links,signal:Connect(callback))
end

local function bind()
	release()
	data = player:FindFirstChild("PlayerData")
	if data then
		table.insert(bindings,data:GetAttributeChangedSignal("BeachPinned"):Connect(invalidate))
		for name in pairs(sources) do
			local stat = data:FindFirstChild(name)
			if stat and stat:IsA("NumberValue") then
				table.insert(bindings,stat:GetAttributeChangedSignal("Exact"):Connect(invalidate))
				table.insert(bindings,stat.Changed:Connect(invalidate))
			end
		end
		local function changed(item)
			if sources[item.Name] then bind() end
		end
		table.insert(bindings,data.ChildAdded:Connect(changed))
		table.insert(bindings,data.ChildRemoved:Connect(changed))
	end
	dirty, scanAge = true, math.huge
end

local function read(stat)
	if not stat or not stat:IsA("NumberValue") then return nil end
	local exact = stat:GetAttribute("Exact")
	if decimal.valid(exact) then return decimal.number(exact) end
	local value = stat.Value
	if value >= 0 and value < math.huge then return value end
end

local function refresh()
	dirty = false
	local ready = data and player:GetAttribute("EconomyReady") == true
	local ultra=ready and data:FindFirstChild("UltraPrestige")
	local reserve=ultra and ultra:GetAttribute("Exact")
	local second = player:GetAttribute("Portal_ToWorld2") == true
	for name, group in pairs(sources) do
		local value = ready and read(data:FindFirstChild(name))
		for _, route in ipairs(group) do
			local active = value ~= nil and value ~= false and (route.world ~= "2" or second)
			local amount = active and value or false
			if active and route.green and route.world=="2" and data:GetAttribute("BeachPinned")==true then
				amount=math.max(amount,decimal.number(balance.beachNeed))
			end
			if active and name=="SuperPrestige" then
				if route.reserve~=reserve or not route.limit then
					route.reserve=reserve
					route.limit=balance.limit(route.steps,reserve)
				end
				amount=math.min(amount,route.limit)
			end
			if route.amount ~= amount then
				route.amount = amount
				local target = active and geometry.target(route,amount) or 0
				if not active or not route.initialized then
					route.value, route.velocity = target, 0
					route.initialized, scanAge = active, math.huge
				elseif (target-route.value)*route.velocity <= 0 then
					route.velocity = 0
				end
				route.target = target
			end
		end
	end
end

local function loadIndex()
	local nextRoutes, groups = {}, {UltraPrestige={}}
	local ok, reason = pcall(function()
		local raw = index.Value
		if raw == "" then return end
		for _, item in ipairs(http:JSONDecode(raw)) do
			local route = geometry.decode(item)
			assert(not nextRoutes[item.id] and type(route.source)=="string","Invalid route")
			nextRoutes[item.id] = route
			local group = groups[route.source] or {}
			groups[route.source] = group
			table.insert(group,route)
		end
	end)
	if not ok then warn("ProgressLineIndex",reason) return end
	for _, route in pairs(routes) do renderer.dispose(route) end
	routes, sources = nextRoutes, groups
	bind()
end

local function observe(child)
	if child.Name=="PlayerData" then bind() end
end
connect(player.ChildAdded,observe)
connect(player.ChildRemoved,observe)
connect(player:GetAttributeChangedSignal("EconomyReady"),invalidate)
connect(player:GetAttributeChangedSignal("Portal_ToWorld2"),invalidate)
connect(index.Changed,loadIndex)
loadIndex()
connect(run.PreRender,function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	auditAge = auditAge+dt
	if auditAge >= 0.2 then
		auditAge = 0
		if player:FindFirstChild("PlayerData") ~= data then bind() end
		dirty = true
	end
	if dirty then refresh() end
	local position = camera.CFrame.Position
	scanAge = scanAge+dt
	local scan = scanAge>=options.scanPeriod or not lastPosition or (lastPosition-position).Magnitude>24
	if scan then lastPosition, scanAge = position, 0 end
	for _,route in pairs(routes) do
		renderer.update(route,math.min(dt,0.12),position,scan)
	end
end)
script.Destroying:Connect(function()
	release()
	for _,link in ipairs(links) do link:Disconnect() end
	for _,route in pairs(routes) do renderer.dispose(route) end
	renderer.close()
end)