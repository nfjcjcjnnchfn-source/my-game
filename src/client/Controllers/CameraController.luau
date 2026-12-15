--!strict

local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local replicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(replicatedStorage:WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("Types"))

type Rig = Types.Rig

local CameraController = {}

local sensitivity = 0.0035
local minPitch = math.rad(-70)
local maxPitch = math.rad(25)
local minDistance = 18
local maxDistance = 90
local zoomStep = 5
local zoomSmoothing = 14
local focusHeight = 6
local collisionPadding = 0.5

local rig: Rig? = nil
local input: any = nil
local yaw = 0
local pitch = math.rad(-15)
local targetDistance = 40
local currentDistance = 40
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

local function update(deltaTime: number)
	local currentRig = rig
	if not currentRig then
		return
	end

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	userInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	local lookDelta: Vector2 = input.getLookDelta()
	yaw -= lookDelta.X * sensitivity
	pitch = math.clamp(pitch - lookDelta.Y * sensitivity, minPitch, maxPitch)
	targetDistance = math.clamp(targetDistance - input.consumeZoom() * zoomStep, minDistance, maxDistance)
	currentDistance += (targetDistance - currentDistance) * math.min(1, deltaTime * zoomSmoothing)

	local focus = currentRig.hull.Position + Vector3.yAxis * focusHeight
	local offset = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0):VectorToWorldSpace(Vector3.new(0, 0, currentDistance))
	local hit = workspace:Raycast(focus, offset, raycastParams)
	local position = if hit then hit.Position - offset.Unit * collisionPadding else focus + offset

	camera.CFrame = CFrame.lookAt(position, focus)
end

function CameraController.attach(newRig: Rig)
	rig = newRig
	raycastParams.FilterDescendantsInstances = { newRig.model }
	local look = newRig.root.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	pitch = math.rad(-15)
end

function CameraController.detach()
	rig = nil
	userInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function CameraController.start(inputController: any)
	input = inputController
	runService:BindToRenderStep("VehicleCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraController
