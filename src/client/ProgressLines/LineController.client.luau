local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage")
local http = game:GetService("HttpService")
local run = game:GetService("RunService")
local options = require(script.Parent:WaitForChild("LineConfig"))
local geometry = require(script.Parent:WaitForChild("LineGeometry"))
local renderer = require(script.Parent:WaitForChild("LineRenderer"))
local index = shared:WaitForChild("ProgressLineIndex")
local data = player:WaitForChild("PlayerData")
local routes, bindings = {}, {}
local ready = false
local age = options.scanPeriod
local function refresh(name)
	local stat = data:FindFirstChild(name)
	local value = ready and stat and stat:IsA("NumberValue") and stat.Value
	for _, route in pairs(routes) do
		if route.source == name then
			local valid = value and value >= 0 and value < math.huge
			local amount = value
			if valid and route.green then
				local best = data:GetAttribute("CashPeak")
				if best then amount = math.max(value,tonumber(best.."e-6") or 0) end
			end
			if route.world == "2" and not player:GetAttribute("Portal_ToWorld2") then valid = false end
			route.target = valid and geometry.target(route,amount) or 0
			if not valid or not route.initialized then
				route.value,route.velocity = route.target,0
				route.initialized = valid
				age = options.scanPeriod
			end
		end
	end
end

local function refreshAll()
	ready = player:GetAttribute("EconomyReady") == true
	local seen = {}
	for _, route in pairs(routes) do
		if not seen[route.source] then
			seen[route.source] = true
			refresh(route.source)
		end
	end
end

local function load()
	if index.Value == "" then return end
	local nextRoutes = {}
	local ok, reason = pcall(function()
		for _, raw in ipairs(http:JSONDecode(index.Value)) do
			nextRoutes[raw.id] = geometry.decode(raw)
		end
	end)
	if not ok then warn("Invalid route data", reason) return end
	for _, route in pairs(routes) do renderer.dispose(route) end
	routes = nextRoutes
	refreshAll()
	age = options.scanPeriod
end

local function observe(stat)
	if not stat:IsA("NumberValue") or bindings[stat] then return end
	bindings[stat] = stat.Changed:Connect(function() refresh(stat.Name) end)
	refresh(stat.Name)
end
data.ChildAdded:Connect(observe)
data.ChildRemoved:Connect(function(stat)
	if bindings[stat] then
		bindings[stat]:Disconnect()
		bindings[stat] = nil
		refresh(stat.Name)
	end
end)
for _, stat in ipairs(data:GetChildren()) do observe(stat) end
player:GetAttributeChangedSignal("EconomyReady"):Connect(refreshAll)
player:GetAttributeChangedSignal("Portal_ToWorld2"):Connect(refreshAll)
data:GetAttributeChangedSignal("CashPeak"):Connect(function() refresh("Cash") end)
index.Changed:Connect(load)
load()
run.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	age = age+dt
	local scan = age >= options.scanPeriod
	if scan then age = 0 end
	local position = camera.CFrame.Position
	for _, route in pairs(routes) do
		renderer.update(route, math.min(dt,0.08), position, scan)
	end
end)