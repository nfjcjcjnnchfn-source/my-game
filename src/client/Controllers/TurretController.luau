local players = game:GetService("Players")
local runService = game:GetService("RunService")
local replicatedStorage = game:GetService("ReplicatedStorage")

local shared = replicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")
local types = require(modules:WaitForChild("Types"))
local vehicleRig = require(modules:WaitForChild("VehicleRig"))
local turretSolver = require(modules:WaitForChild("TurretSolver"))
local net = require(shared:WaitForChild("Net"))

type Rig = types.Rig
type TurretState = types.TurretState
type RemoteEntry = {
	model: Model,
	rig: Rig?,
	yaw: number,
	pitch: number,
}

local turretController = {}

local localPlayer = players.LocalPlayer
local sendInterval = 1 / 15
local sendThreshold = 0.05
local aimDistance = 4700
local remoteSmoothing = 12

local ownRig: Rig? = nil
local ownState: TurretState? = nil
local remoteEntries: { [Model]: RemoteEntry } = {}
local aimEvent: UnreliableRemoteEvent? = nil
local sendTimer = 0
local lastSentPoint = Vector3.zero
local aimPoint = Vector3.zero
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

local function computeAimPoint(): Vector3
	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5)
	local direction = ray.Direction * aimDistance
	local hit = workspace:Raycast(ray.Origin, direction, raycastParams)
	return if hit then hit.Position else ray.Origin + direction
end

local mouse = game:GetService("UserInputService")
local controls = require(script.Parent:WaitForChild("InputController"))
local lockEvent
local focused = true
mouse.WindowFocusReleased:Connect(function() focused = false end)
mouse.WindowFocused:Connect(function() focused = true end)

local function updateOwn(deltaTime: number)
	local rig = ownRig
	local state = ownState
	if not rig or not state then
		return
	end

	local locked = focused and not controls.blocked() and mouse:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	if lockEvent and locked ~= state.locked then
		state.locked = locked
		lockEvent:FireServer(rig.model, locked)
		sendTimer = 1
	end
	if state.locked then
		state.yawSpeed, state.pitchSpeed = 0, 0
		turretSolver.apply(state, rig)
		return
	end
	aimPoint = computeAimPoint()
	local yaw, pitch = turretSolver.solve(state, rig, aimPoint)
	turretSolver.step(state, yaw, pitch, deltaTime)
	turretSolver.apply(state, rig)

	sendTimer += deltaTime
	if sendTimer >= sendInterval and aimEvent and (sendTimer >= 0.35 or (aimPoint - lastSentPoint).Magnitude > sendThreshold) then
		sendTimer = 0
		lastSentPoint = aimPoint
		aimEvent:FireServer(aimPoint)
	end
end

local function updateRemotes(deltaTime: number)
	local alpha = 1 - math.exp(-deltaTime * remoteSmoothing)
	for model, entry in remoteEntries do
		local rig = entry.rig
		if not rig then
			rig = vehicleRig.find(model)
			entry.rig = rig
			if not rig then
				continue
			end
		end

		local targetYaw = model:GetAttribute("TurretYaw")
		local targetPitch = model:GetAttribute("GunPitch")
		if type(targetYaw) ~= "number" or type(targetPitch) ~= "number" then
			continue
		end

		entry.yaw = turretSolver.wrapAngle(entry.yaw + turretSolver.wrapAngle(targetYaw - entry.yaw) * alpha)
		entry.pitch += (targetPitch - entry.pitch) * alpha
		turretSolver.applyAngles(rig, entry.yaw, entry.pitch)
	end
end

local function update(deltaTime: number)
	updateOwn(deltaTime)
	updateRemotes(deltaTime)
end

local function trackModel(model: Model)
	if model:GetAttribute("OwnerUserId") == localPlayer.UserId or remoteEntries[model] then
		return
	end
	remoteEntries[model] = {
		model = model,
		rig = nil,
		yaw = 0,
		pitch = 0,
	}
end

function turretController.getAimPoint(): Vector3
	return aimPoint
end

function turretController.getState(): TurretState?
	return ownState
end

function turretController.attach(rig: Rig, config: any)
	remoteEntries[rig.model] = nil
	ownRig = rig
	ownState = turretSolver.new(rig, config)
	raycastParams.FilterDescendantsInstances = { rig.model }
	sendTimer = sendInterval
end

function turretController.detach()
	ownRig = nil
	ownState = nil
end

function turretController.start(vehicles: Instance)
	task.spawn(function()
		aimEvent = net.unreliableEvent(net.names.aimUpdate)
		lockEvent = net.remoteEvent("ChampionLock")
	end)

	vehicles.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			trackModel(child)
		end
	end)
	vehicles.ChildRemoved:Connect(function(child)
		if child:IsA("Model") then
			remoteEntries[child] = nil
		end
	end)
	for _, child in vehicles:GetChildren() do
		if child:IsA("Model") then
			trackModel(child)
		end
	end

	runService:BindToRenderStep("VehicleTurret", Enum.RenderPriority.Camera.Value + 2, update)
end

return turretController