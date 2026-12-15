--!strict

local runService = game:GetService("RunService")
local replicatedStorage = game:GetService("ReplicatedStorage")

local shared = replicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")
local Types = require(modules:WaitForChild("Types"))
local TurretSolver = require(modules:WaitForChild("TurretSolver"))
local Net = require(shared:WaitForChild("Net"))
local VehicleService = require(script.Parent:WaitForChild("VehicleService"))

type Rig = Types.Rig
type TurretState = Types.TurretState
type Entry = {
	rig: Rig,
	state: TurretState,
	aimPoint: Vector3,
	replicatedYaw: number,
	replicatedPitch: number,
	replicateTimer: number,
	requestCount: number,
	requestWindow: number,
}

local TurretService = {}

local replicationInterval = 1 / 15
local maxAimDistance = 5000
local maxRequestsPerSecond = 40
local angleEpsilon = 1e-3

local entries: { [Player]: Entry } = {}

local function onSpawned(player: Player, rig: Rig)
	local root = rig.root
	entries[player] = {
		rig = rig,
		state = TurretSolver.new(rig, VehicleService.getConfig(rig.vehicleId)),
		aimPoint = root.Position + root.CFrame.LookVector * 1000,
		replicatedYaw = 0,
		replicatedPitch = 0,
		replicateTimer = 0,
		requestCount = 0,
		requestWindow = os.clock(),
	}
end

local function onRemoved(player: Player, rig: Rig)
	local entry = entries[player]
	if entry and entry.rig == rig then
		entries[player] = nil
	end
end

local function onAimUpdate(player: Player, aimPoint: unknown)
	local entry = entries[player]
	if not entry or typeof(aimPoint) ~= "Vector3" then
		return
	end

	local point = aimPoint :: Vector3
	if point.X ~= point.X or point.Y ~= point.Y or point.Z ~= point.Z then
		return
	end

	local now = os.clock()
	if now - entry.requestWindow >= 1 then
		entry.requestWindow = now
		entry.requestCount = 0
	end
	entry.requestCount += 1
	if entry.requestCount > maxRequestsPerSecond then
		return
	end

	if (point - entry.rig.root.Position).Magnitude > maxAimDistance then
		return
	end

	entry.aimPoint = point
end

local function step(deltaTime: number)
	for _, entry in entries do
		local rig = entry.rig
		local state = entry.state
		local yaw, pitch = TurretSolver.solve(state, rig, entry.aimPoint)
		TurretSolver.step(state, yaw, pitch, deltaTime)
		TurretSolver.apply(state, rig)

		entry.replicateTimer += deltaTime
		if entry.replicateTimer >= replicationInterval then
			entry.replicateTimer = 0
			if math.abs(state.yaw - entry.replicatedYaw) > angleEpsilon or math.abs(state.pitch - entry.replicatedPitch) > angleEpsilon then
				entry.replicatedYaw = state.yaw
				entry.replicatedPitch = state.pitch
				rig.model:SetAttribute("TurretYaw", state.yaw)
				rig.model:SetAttribute("GunPitch", state.pitch)
			end
		end
	end
end

function TurretService.getState(player: Player): TurretState?
	local entry = entries[player]
	return if entry then entry.state else nil
end

function TurretService.start()
	Net.unreliableEvent(Net.names.aimUpdate).OnServerEvent:Connect(onAimUpdate)
	VehicleService.onSpawned(onSpawned)
	VehicleService.onRemoved(onRemoved)
	runService.Heartbeat:Connect(step)
end

return TurretService
