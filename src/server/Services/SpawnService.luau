local players = game:GetService("Players")

local vehicleService = require(script.Parent:WaitForChild("VehicleService"))

local spawnService = {}

local respawnDelay = 3
local clearanceRadius = 25
local spawnLift = 1

local spawnPoints: { BasePart } = {}
local nextIndex = 1

local function collectSpawnPoints(folder: Instance)
	table.clear(spawnPoints)
	for _, child in folder:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(spawnPoints, child)
		end
	end
	table.sort(spawnPoints, function(a, b)
		return a.Name < b.Name
	end)
	nextIndex = 1
end

local function isClear(position: Vector3): boolean
	for _, rig in vehicleService.getActive() do
		if (rig.root.Position - position).Magnitude < clearanceRadius then
			return false
		end
	end
	return true
end

local function pickSpawn(): CFrame
	local count = #spawnPoints
	if count == 0 then
		return CFrame.new(0, 10, 0)
	end

	for offset = 0, count - 1 do
		local index = (nextIndex + offset - 1) % count + 1
		local point = spawnPoints[index]
		if isClear(point.Position) then
			nextIndex = index % count + 1
			return point.CFrame
		end
	end

	local point = spawnPoints[nextIndex]
	nextIndex = nextIndex % count + 1
	return point.CFrame
end

local function getVehicleId(player: Player): string
	local selected = player:GetAttribute("SelectedVehicleId")
	if type(selected) == "string" and vehicleService.hasVehicle(selected) then
		return selected
	end
	return vehicleService.defaultVehicleId
end

function spawnService.spawnPlayer(player: Player)
	if player.Parent ~= players then
		return
	end
	local spawnFrame = pickSpawn() * CFrame.new(0, spawnLift, 0)
	local id = getVehicleId(player)
	if id == "GB140_Champion" then
		local params = RaycastParams.new()
		params.RespectCanCollide = true
		params.IgnoreWater = true
		params.FilterDescendantsInstances = {workspace.Vehicles}
		local lift = 0
		for _, x in ipairs({-5.5, 0, 5.5}) do
			for _, z in ipairs({-11, 0, 11}) do
				local probe = spawnFrame:PointToWorldSpace(Vector3.new(x, -3, z))
				local hit = workspace:Raycast(probe + Vector3.yAxis * 6, -Vector3.yAxis * 10, params)
				if hit then lift = math.max(lift, hit.Position.Y - probe.Y + 0.25) end
			end
		end
		spawnFrame = spawnFrame + Vector3.yAxis * lift
	end
	vehicleService.spawn(player, id, spawnFrame)
end

function spawnService.start()
	local folder = workspace:FindFirstChild("SpawnPoints")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SpawnPoints"
		folder.Parent = workspace
	end
	collectSpawnPoints(folder)
	folder.ChildAdded:Connect(function()
		collectSpawnPoints(folder)
	end)
	folder.ChildRemoved:Connect(function()
		collectSpawnPoints(folder)
	end)

	vehicleService.onRemoved(function(player: Player)
		task.delay(respawnDelay, function()
			if player.Parent == players and not vehicleService.getRig(player) then
				spawnService.spawnPlayer(player)
			end
		end)
	end)

	players.PlayerAdded:Connect(spawnService.spawnPlayer)
	for _, player in players:GetPlayers() do
		task.spawn(spawnService.spawnPlayer, player)
	end
end

return spawnService