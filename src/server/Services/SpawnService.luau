--!strict

local players = game:GetService("Players")

local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

local SpawnService = {}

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
	for _, rig in VehicleService.getActive() do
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
	if type(selected) == "string" and VehicleService.hasVehicle(selected) then
		return selected
	end
	return VehicleService.defaultVehicleId
end

function SpawnService.spawnPlayer(player: Player)
	if player.Parent ~= players then
		return
	end
	VehicleService.spawn(player, getVehicleId(player), pickSpawn() * CFrame.new(0, spawnLift, 0))
end

function SpawnService.start()
	local folder = workspace:WaitForChild("SpawnPoints")
	collectSpawnPoints(folder)
	folder.ChildAdded:Connect(function()
		collectSpawnPoints(folder)
	end)
	folder.ChildRemoved:Connect(function()
		collectSpawnPoints(folder)
	end)

	VehicleService.onRemoved(function(player: Player)
		task.delay(respawnDelay, function()
			if player.Parent == players and not VehicleService.getRig(player) then
				SpawnService.spawnPlayer(player)
			end
		end)
	end)

	players.PlayerAdded:Connect(SpawnService.spawnPlayer)
	for _, player in players:GetPlayers() do
		task.spawn(SpawnService.spawnPlayer, player)
	end
end

return SpawnService
