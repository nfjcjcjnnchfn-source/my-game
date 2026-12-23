local shared = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local config = require(shared:WaitForChild("PortalConfig"))
local logic = require(shared:WaitForChild("PortalLogic"))
local balance = require(shared:WaitForChild("AscensionBalance"))
local distance = require(shared:WaitForChild("PortalRange"))
local sessions = {}
local portals, worlds = {}, {}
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

local function unlock(player,id)
	player:SetAttribute("Portal_"..id,true)
end

local function locate(portal)
	local part = portal.instance
	if not part or not part:IsDescendantOf(workspace) then
		part = workspace:FindFirstChild(portal.guiPartName, true)
		portal.instance = part
	end
	return part
end

local function check(player,portal)
	if not portal.hasRequirements or player:GetAttribute("Portal_"..portal.id) then return true end
	if not player:GetAttribute("EconomyReady") then return false end
	if portal.id == balance.worldPortal then
		local data = player:FindFirstChild("PlayerData")
		if balance.meets(data) then
			unlock(player,portal.id)
			return true
		end
		return false
	end
	local part = locate(portal)
	local preview = part and part:FindFirstChild(portal.previewName or config.Defaults.previewName, true)
	if logic.meets(player, preview, config.StatsFolderName) then
		unlock(player,portal.id)
		return true
	end
	return false
end

players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
task.spawn(function()
	while task.wait(0.35) do
		for _,player in ipairs(players:GetPlayers()) do
			if player:GetAttribute("EconomyReady") then
				for _,portal in pairs(portals) do check(player,portal) end
			end
		end
	end
end)

local function travel(player, id, menu)
	if not player:GetAttribute("EconomyReady") then return end
	local session = sessions[player] or {nextUse=0}
	sessions[player] = session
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
		if player:GetAttribute("PassesPaused") or not world or not player:GetAttribute("HasGamepass_1898720210") then return end
		if world.unlock and not player:GetAttribute("Portal_"..world.unlock) then return end
		destination = world.targetName
	else
		local portal = portals[id]
		if not portal then return end
		local part = locate(portal)
		if not part or distance(part, portal, root.Position) > 35 then return end
		if not check(player,portal) then return end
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
	for _,world in ipairs(config.Worlds) do
		if world.targetName==destination then
			player:SetAttribute("CurrentWorld",world.id)
			break
		end
	end
	arrived:FireClient(player, destination)
	local sky = shared:FindFirstChild("ChangeSkyEvent")
	if sky and destination == "World2Part" then sky:FireClient(player, "World2Sky")
	elseif sky and destination == "World2PartBack" then sky:FireClient(player, "MainSky") end
end
request.OnServerEvent:Connect(function(player, id) travel(player, id, false) end)
worldRequest.OnServerEvent:Connect(function(player, id) travel(player, id, true) end)
network.Parent = shared