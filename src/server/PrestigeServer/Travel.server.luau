local shared = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local config = require(shared:WaitForChild("PortalConfig"))
local logic = require(shared:WaitForChild("PortalLogic"))
local store = game:GetService("DataStoreService"):GetDataStore("PortalData_v1")
local distance = require(shared:WaitForChild("PortalRange"))
local sessions = {}
local portals, worlds = {}, {}
local pending = 0
local network = Instance.new("Folder")
network.Name = "PortalRemotes"
local function remote(name)
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = network
	return event
end
local request = remote("RequestTeleport")
local worldRequest = remote("RequestWorldTeleport")
local arrived = remote("Arrived")

for _, portal in ipairs(config.Portals) do portals[portal.id] = portal end
for _, world in ipairs(config.Worlds) do worlds[world.id] = world end

local function persist(session)
	if session.writing or not session.dirty then return end
	session.writing = true
	pending = pending + 1
	task.spawn(function()
		for attempt = 1, 4 do
			session.dirty = false
			local ok, reason = pcall(function()
				store:UpdateAsync(session.key, function(old)
					local data = old or {}
					data.unlocked = data.unlocked or {}
					for id in pairs(session.open) do data.unlocked[id] = true end
					return data
				end)
			end)
			if not ok then
				session.dirty = true
				warn(session.key, reason)
			end
			if not session.dirty then break end
			if attempt < 4 then task.wait(attempt) end
		end
		session.writing = false
		pending = pending - 1
	end)
end

local function unlock(player, session, id, fresh)
	session.open[id] = true
	player:SetAttribute("Portal_" .. id, true)
	if fresh then
		session.dirty = true
		persist(session)
	end
end

local function join(player)
	if sessions[player] then return end
	local session = {key = "u_" .. player.UserId, open = {}, nextUse = 0}
	sessions[player] = session
	for attempt = 1, 4 do
		local ok, data = pcall(store.GetAsync, store, session.key)
		if sessions[player] ~= session then return end
		if ok then
			if type(data) == "table" and type(data.unlocked) == "table" then
				for id, value in pairs(data.unlocked) do
					if value == true and portals[id] then unlock(player, session, id, false) end
				end
			end
			return
		end
		warn(session.key, data)
		task.wait(2 * attempt)
	end
end

local function locate(portal)
	local part = portal.instance
	if not part or not part:IsDescendantOf(workspace) then
		part = workspace:FindFirstChild(portal.guiPartName, true)
		portal.instance = part
	end
	return part
end

local function check(player, session, portal)
	if not portal.hasRequirements or session.open[portal.id] then return true end
	if not player:GetAttribute("EconomyReady") then return false end
	local part = locate(portal)
	local preview = part and part:FindFirstChild(portal.previewName or config.Defaults.previewName, true)
	if logic.meets(player, preview, config.StatsFolderName) then
		unlock(player, session, portal.id, true)
		return true
	end
	return false
end

players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then persist(session) end
	sessions[player] = nil
end)
for _, player in ipairs(players:GetPlayers()) do task.spawn(join, player) end
game:BindToClose(function()
	for _, session in pairs(sessions) do persist(session) end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do task.wait(0.1) end
end)
task.spawn(function()
	local retryAt = 0
	while task.wait(0.35) do
		local retry = os.clock() >= retryAt
		if retry then retryAt = os.clock() + 60 end
		for player, session in pairs(sessions) do
			for _, portal in pairs(portals) do check(player, session, portal) end
			if retry then persist(session) end
		end
	end
end)

local function travel(player, id, menu)
	local session = sessions[player]
	local now = os.clock()
	if not session or type(id) ~= "string" or now < session.nextUse then return end
	session.nextUse = now + 0.4
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local body = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not body or body.Health <= 0 then return end
	local destination
	if menu then
		local world = worlds[id]
		if not world or not player:GetAttribute("HasGamepass_1898720210") then return end
		if world.unlock and not session.open[world.unlock] then return end
		destination = world.targetName
	else
		local portal = portals[id]
		if not portal then return end
		local part = locate(portal)
		if not part or distance(part, portal, root.Position) > 35 then return end
		if not check(player, session, portal) then return end
		destination = portal.targetName
	end
	local target = workspace:FindFirstChild(destination, true)
	if target and not target:IsA("BasePart") and not target:IsA("Model") then
		target = target:FindFirstChildWhichIsA("BasePart", true)
	end
	if not target then warn("Missing destination", destination) return end
	local cf = target:IsA("Model") and target.PrimaryPart and target.PrimaryPart.CFrame or target:GetPivot()
	session.nextUse = now + 1
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(cf * CFrame.new(0, 3, 0))
	arrived:FireClient(player, destination)
	local sky = shared:FindFirstChild("ChangeSkyEvent")
	if sky and destination == "World2Part" then sky:FireClient(player, "World2Sky")
	elseif sky and destination == "World2PartBack" then sky:FireClient(player, "MainSky") end
end
request.OnServerEvent:Connect(function(player, id) travel(player, id, false) end)
worldRequest.OnServerEvent:Connect(function(player, id) travel(player, id, true) end)
network.Parent = shared
