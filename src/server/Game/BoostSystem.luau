--[[local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Events = ReplicatedStorage:WaitForChild("Events")
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")
local ChatEvent = Events:WaitForChild("Chat")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local BoostEvents = Events:WaitForChild("Boosts")
local ActivateFunc = BoostEvents:WaitForChild("Activate")
local NotifyEvent = BoostEvents:WaitForChild("Notify")
local UpdateActiveEvent = BoostEvents:WaitForChild("UpdateActive")
local CrateUpdateEvent = BoostEvents:WaitForChild("CrateUpdate")

local BoostSystem = {}

-- Active boosts storage (not saved, server-side only)
-- ActiveBoosts[player] = { Muscle = {Multiplier=2, EndTime=os.time()+duration}, Coins = {...} }
local ActiveBoosts = {}

-- Crate system state
local activeCrate = nil
local crateTimer = 0
local cratePlayer = nil
local crateConnection = nil
local crateLoopRunning = false
local lastTickTime = nil

-- Zone configuration
local ZONE_RADIUS = 25
local STRIP_COUNT = 12
local ringAngle = 0

-- Boost types configuration
local BoostTypes = {
	Muscle = {
		Name = "Muscle",
		Multiplier = 2,
		Icon = "rbxassetid://88115382319219",
		Color = Color3.new(1, 0.3, 0.3),
	},
	Coins = {
		Name = "Coins",
		Multiplier = 2,
		Icon = "rbxassetid://3752743158",
		Color = Color3.new(1, 0.85, 0.2),
	},
}

-- Random spawn positions around the map
local SpawnPositions = {
	Vector3.new(-844, 0, -535),
	Vector3.new(-554, 0, 565),
	Vector3.new(-1232, 0, -478),
	Vector3.new(-1321, 0, -7),
	Vector3.new(-200, 0, -200),
	Vector3.new(-400, 0, 400),
	Vector3.new(-1000, 0, 300),
	Vector3.new(-700, 0, -300),
	Vector3.new(-300, 0, 600),
	Vector3.new(-1100, 0, 100),
}

-- Get boost multiplier for a player (called by Network, GiveAndLoadTool, Animator)
function BoostSystem.GetBoostMultiplier(player, boostType)
	local boosts = ActiveBoosts[player]
	if not boosts then return 1 end
	local boost = boosts[boostType]
	if not boost then return 1 end
	if os.time() >= boost.EndTime then
		boosts[boostType] = nil
		return 1
	end
	return boost.Multiplier
end

-- Get all active boosts for a player (for client display)
local function getActiveBoostsData(player)
	local boosts = ActiveBoosts[player]
	if not boosts then return {} end
	local result = {}
	for type, data in pairs(boosts) do
		if os.time() < data.EndTime then
			result[type] = {
				Multiplier = data.Multiplier,
				EndTime = data.EndTime,
			}
			else
			boosts[type] = nil
		end
	end
	return result
end

-- Send active boosts update to client
local function sendActiveBoostsUpdate(player)
	UpdateActiveEvent:FireClient(player, getActiveBoostsData(player))
end

-- Activate a boost from inventory
local function activateBoost(player, boostIndex)
	local result = false
	local errMsg = ""
	DataManager:UpdatePlayerData(player, function(dt)
		local inventory = dt.Stats.BoostInventory
		if not inventory or not inventory[boostIndex] then
			errMsg = "Boost not found"
			return
		end
		local boostData = inventory[boostIndex]
		if not ActiveBoosts[player] then
			ActiveBoosts[player] = {}
		end
		-- Check if ANY boost is already active (1 boost at a time)
		if ActiveBoosts[player] then
			for activeType, activeData in pairs(ActiveBoosts[player]) do
				if os.time() < activeData.EndTime then
					errMsg = "You already have an active boost! Wait for it to expire."
					return
				end
			end
		end
		-- Activate the boost
		ActiveBoosts[player][boostData.Type] = {
			Multiplier = boostData.Multiplier,
			EndTime = os.time() + boostData.Duration,
		}
		-- Remove from inventory
		table.remove(inventory, boostIndex)
		result = true
	end)
	sendActiveBoostsUpdate(player)
	return result, errMsg
end

-- Create a crate model at the given position
local function createCrateModel(position)
	local crateModel = Instance.new("Model")
	crateModel.Name = "BoostCrate"

	-- Clone BoxAI from ServerStorage as the crate
	local boxTemplate = ServerStorage:FindFirstChild("BoxAI")
	local cratePart
	if boxTemplate then
		cratePart = boxTemplate:Clone()
		cratePart.Name = "Crate"
		cratePart.Anchored = true
		cratePart.CanCollide = false
		cratePart.CFrame = CFrame.new(position + Vector3.new(0, cratePart.Size.Y / 2, 0))
		cratePart.Parent = crateModel
	else
		-- Fallback: simple brown box
		cratePart = Instance.new("Part")
		cratePart.Name = "Crate"
		cratePart.Size = Vector3.new(6, 6, 6)
		cratePart.Position = position + Vector3.new(0, 3, 0)
		cratePart.Anchored = true
		cratePart.CanCollide = false
		cratePart.Material = Enum.Material.Wood
		cratePart.Color = Color3.new(0.45, 0.25, 0.1)
		cratePart.Shape = Enum.PartType.Block
		cratePart.CFrame = CFrame.new(position + Vector3.new(0, cratePart.Size.Y / 2, 0))
		cratePart.Parent = crateModel
	end

	-- Rotating blue flat strips on the ground (width + length, no height)
	local ringModel = Instance.new("Model")
	ringModel.Name = "RotatingRing"
	ringModel.Parent = crateModel

	local stripY = position.Y + 0.1 -- just above ground
	for i = 1, STRIP_COUNT do
		local angle = (i - 1) * (2 * math.pi / STRIP_COUNT)
		local x = position.X + math.cos(angle) * ZONE_RADIUS
		local z = position.Z + math.sin(angle) * ZONE_RADIUS
		-- Tangent direction to orient strip length along the circle
		local tangentX = -math.sin(angle)
		local tangentZ = math.cos(angle)
		local strip = Instance.new("Part")
		strip.Name = "Strip" .. tostring(i)
		strip.Size = Vector3.new(2, 0.2, 10) -- width=2, height=0.2 (flat), length=10
		strip.Material = Enum.Material.Neon
		strip.Color = Color3.new(0.2, 0.6, 1)
		strip.Anchored = true
		strip.CanCollide = false
		strip.CFrame = CFrame.lookAt(
			Vector3.new(x, stripY, z),
			Vector3.new(x + tangentX * 10, stripY, z + tangentZ * 10)
		)
		strip.Parent = ringModel
	end

	-- BillboardGui for timer display
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TimerDisplay"
	billboard.Size = UDim2.new(0, 200, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = cratePart

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Name = "TimerLabel"
	timerLabel.Size = UDim2.new(1, 0, 1, 0)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Font = Enum.Font.Cartoon
	timerLabel.TextSize = 40
	timerLabel.TextScaled = true
	timerLabel.TextColor3 = Color3.new(1, 1, 1)
	timerLabel.Text = "Open Crate!"
	timerLabel.ZIndex = 10
	local timerStroke = Instance.new("UIStroke")
	timerStroke.Color = Color3.new(0, 0, 0)
	timerStroke.Thickness = 2
	timerStroke.Parent = timerLabel
	timerLabel.Parent = billboard

	crateModel.PrimaryPart = cratePart
	return crateModel
end

-- Check if a player's character is within the crate zone
local function isPlayerInZone(player, crateModel)
	if not player.Character then return false end
	local hrp = player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local cratePos = crateModel.PrimaryPart.Position
	local playerPos = hrp.Position
	local distance = (Vector3.new(cratePos.X, 0, cratePos.Z) - Vector3.new(playerPos.X, 0, playerPos.Z)).Magnitude
	return distance <= ZONE_RADIUS -- Zone radius
end

-- Get all players currently in the zone
local function getPlayersInZone(crateModel)
	local playersInZone = {}
	for _, player in Players:GetPlayers() do
		if isPlayerInZone(player, crateModel) then
			table.insert(playersInZone, player)
		end
	end
	return playersInZone
end

-- Give a random boost to a player
local function giveRandomBoost(player)
	local boostTypes = {"Muscle", "Coins"}
	local chosenType = boostTypes[math.random(1, #boostTypes)]
	-- Weighted durations: 5 min (50%), 10 min (30%), 15 min (10%)
	local durations = {
		{time = 300, weight = 50},  -- 5 min (50%)
		{time = 600, weight = 30},  -- 10 min (30%)
		{time = 900, weight = 10},  -- 15 min (10%)
	}
	local totalWeight = 0
	for _, d in ipairs(durations) do
		totalWeight = totalWeight + d.weight
	end
	local roll = math.random(1, totalWeight)
	local duration = 300
	for _, d in ipairs(durations) do
		if roll <= d.weight then
			duration = d.time
			break
		end
		roll = roll - d.weight
	end
	local multiplier = 2

	local boostItem = {
		Type = chosenType,
		Multiplier = multiplier,
		Duration = duration,
	}

	DataManager:UpdatePlayerData(player, function(dt)
		if not dt.Stats.BoostInventory then
			dt.Stats.BoostInventory = {}
		end
		table.insert(dt.Stats.BoostInventory, boostItem)
	end)

	-- Notify the player
	local timeStr = ""
	local minutes = math.floor(duration / 60)
	local seconds = duration % 60
	if seconds == 0 then
		timeStr = minutes .. " min"
	else
		timeStr = minutes .. "m " .. seconds .. "s"
	end

	NotifyEvent:FireClient(player, {
		Type = chosenType,
		Multiplier = multiplier,
		Duration = duration,
		DurationText = timeStr,
	})

	-- Chat announcement
	local txt = string.format("%s found a x%d %s Boost (%s) in a crate!", player.Name, multiplier, chosenType, timeStr)
	ChatEvent:FireAllClients(txt, {r = 255, g = 215, b = 0})
end

-- Spawn a new crate
local function spawnCrate()
	-- Remove existing crate if any
	if activeCrate then
		activeCrate:Destroy()
		activeCrate = nil
		cratePlayer = nil
		crateTimer = 0
		if crateConnection then
			crateConnection:Disconnect()
			crateConnection = nil
		end
	end

	-- Pick random position
	local pos = SpawnPositions[math.random(1, #SpawnPositions)]
	pos = pos + Vector3.new(math.random(-50, 50), 0, math.random(-50, 50))

	-- Find actual ground height via raycast
	local rayOrigin = Vector3.new(pos.X, 200, pos.Z)
	local rayDir = Vector3.new(0, -400, 0)
	local hit = workspace:Raycast(rayOrigin, rayDir)
	if hit then
		pos = Vector3.new(pos.X, hit.Position.Y + 0.5, pos.Z)
	else
		pos = Vector3.new(pos.X, 0.5, pos.Z)
	end

	-- Create and parent crate
	activeCrate = createCrateModel(pos)
	activeCrate.Parent = Workspace

	-- Reset timer state
	crateTimer = 10
	cratePlayer = nil

	-- Notify all clients about new crate
	CrateUpdateEvent:FireAllClients({
		Action = "Spawn",
		Position = pos,
	})

	-- Chat notification (green, slightly bold)
	ChatEvent:FireAllClients("Spawn Box appeared! Grab it faster!", {r = 0, g = 255, b = 0}, "GothamMedium")

	-- Start monitoring the zone
	if crateConnection then
		crateConnection:Disconnect()
	end
	crateConnection = RunService.Heartbeat:Connect(function(dt)
		if not activeCrate or not activeCrate.Parent then
			crateConnection:Disconnect()
			crateConnection = nil
			return
		end

		-- Rotate blue flat strips around the zone on the ground
		ringAngle = ringAngle + (dt or 0.016) * 1.5
		local ring = activeCrate:FindFirstChild("RotatingRing")
		if ring then
			local centerPos = activeCrate.PrimaryPart.Position
			local stripY = centerPos.Y - (activeCrate.PrimaryPart.Size.Y / 2) + 0.1 -- ground level
			for i, strip in ipairs(ring:GetChildren()) do
				if strip:IsA("BasePart") then
					local baseAngle = (i - 1) * (2 * math.pi / STRIP_COUNT) + ringAngle
					local x = centerPos.X + math.cos(baseAngle) * ZONE_RADIUS
					local z = centerPos.Z + math.sin(baseAngle) * ZONE_RADIUS
					local tangentX = -math.sin(baseAngle)
					local tangentZ = math.cos(baseAngle)
					strip.CFrame = CFrame.lookAt(
						Vector3.new(x, stripY, z),
						Vector3.new(x + tangentX * 10, stripY, z + tangentZ * 10)
					)
				end
			end
		end

		local playersInZone = getPlayersInZone(activeCrate)
		local zoneCount = #playersInZone

		if zoneCount == 1 then
			-- Only one player in zone, start/continue timer
			if cratePlayer ~= playersInZone[1] then
				cratePlayer = playersInZone[1]
				crateTimer = 10
				lastTickTime = os.clock()
			end

			local now = os.clock()
			if not lastTickTime then lastTickTime = now end
			local dt = now - lastTickTime
			lastTickTime = now
			crateTimer = crateTimer - dt

			-- Update timer display
			local displayTime = math.ceil(crateTimer)
			local billboard = activeCrate.PrimaryPart:FindFirstChild("TimerDisplay")
			if billboard then
				local label = billboard:FindFirstChild("TimerLabel")
				if label then
					if displayTime > 0 then
						label.Text = tostring(displayTime)
						label.TextColor3 = Color3.new(1, 1, 1)
					else
						label.Text = "OPENING..."
					end
				end
			end

			-- Update clients in zone
			CrateUpdateEvent:FireAllClients({
				Action = "Timer",
				Time = displayTime,
				Player = cratePlayer and cratePlayer.Name or "",
			})

			if crateTimer <= 0 then
				-- Give boost to the player
				giveRandomBoost(cratePlayer)

				-- Destroy crate
				activeCrate:Destroy()
				activeCrate = nil
				cratePlayer = nil
				crateTimer = 0
				crateConnection:Disconnect()
				crateConnection = nil

				CrateUpdateEvent:FireAllClients({Action = "Despawn"})
			end
		elseif zoneCount == 0 then
			-- No one in zone, reset
			if cratePlayer then
				cratePlayer = nil
				crateTimer = 10
				lastTickTime = nil
				local billboard = activeCrate.PrimaryPart:FindFirstChild("TimerDisplay")
				if billboard and billboard:FindFirstChild("TimerLabel") then
					billboard.TimerLabel.Text = "Open Crate!"
					billboard.TimerLabel.TextColor3 = Color3.new(1, 1, 1)
				end
				CrateUpdateEvent:FireAllClients({
					Action = "Timer",
					Time = 10,
				Player = "",
				})
			end
		else
			-- More than one player, timer paused
			lastTickTime = os.clock()
			local billboard = activeCrate.PrimaryPart:FindFirstChild("TimerDisplay")
			if billboard and billboard:FindFirstChild("TimerLabel") then
				billboard.TimerLabel.Text = "TOO MANY PLAYERS!"
				billboard.TimerLabel.TextColor3 = Color3.new(1, 0.2, 0.2)
			end
			CrateUpdateEvent:FireAllClients({
				Action = "Timer",
				Time = -1, -- Indicates paused
				Player = "",
			})
		end
	end)
end

-- Periodic boost expiration checker
local function startBoostExpirationLoop()
	task.spawn(function()
		while true do
			task.wait(1)
			for player, boosts in ActiveBoosts do
				local changed = false
				for type, data in boosts do
					if os.time() >= data.EndTime then
						boosts[type] = nil
						changed = true
					end
				end
				if changed and player.Parent then
					sendActiveBoostsUpdate(player)
				end
			end
		end
	end)
end

-- Clean up when player leaves
Players.PlayerRemoving:Connect(function(player)
	ActiveBoosts[player] = nil
end)

-- Handle boost activation from client
ActivateFunc.OnServerInvoke = function(player, boostIndex)
	return activateBoost(player, boostIndex)
end

-- Send active boosts to player on join
Players.PlayerAdded:Connect(function(player)
	task.wait(5) -- Wait for data to load
	if player.Parent then
		sendActiveBoostsUpdate(player)
	end
end)

-- Public function to spawn a crate manually (used by admin panel)
function BoostSystem.SpawnCrate()
	spawnCrate()
end

function BoostSystem:Init()
	-- Start crate spawning loop (every 15 minutes)
	task.spawn(function()
		-- Initial spawn after 30 seconds
		task.wait(30)
		spawnCrate()

		-- Then every 15 minutes
		while true do
			task.wait(900) -- 15 minutes
			spawnCrate()
		end
	end)

	-- Start boost expiration checker
	startBoostExpirationLoop()

	-- Handle existing players
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			task.wait(5)
			if player.Parent then
				sendActiveBoostsUpdate(player)
			end
		end)
	end
end

return BoostSystem]]

return false