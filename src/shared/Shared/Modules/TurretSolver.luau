--!strict

local Types = require(script.Parent:WaitForChild("Types"))

type Rig = Types.Rig
type TurretState = Types.TurretState

local TurretSolver = {}

local tau = math.pi * 2

local function wrapAngle(angle: number): number
	return (angle + math.pi) % tau - math.pi
end

TurretSolver.wrapAngle = wrapAngle

function TurretSolver.new(rig: Rig, config: any): TurretState
	local handling = config.gunHandling
	local arcLeft = math.rad(handling.turretArcLeft)
	local arcRight = math.rad(handling.turretArcRight)

	return {
		yaw = 0,
		pitch = 0,
		minPitch = math.rad(handling.minElevation),
		maxPitch = math.rad(handling.maxElevation),
		traverseSpeed = math.rad(handling.turretTraverseSpeed),
		elevationSpeed = math.rad(handling.elevationSpeed),
		arcLeft = arcLeft,
		arcRight = arcRight,
		isLimited = arcLeft + arcRight < tau - 1e-3,
		turretToGunJoint = rig.turretMotor.C1:Inverse() * rig.gunMotor.C0,
	}
end

function TurretSolver.solve(state: TurretState, rig: Rig, aimPoint: Vector3): (number, number)
	local turretJoint = rig.hull.CFrame * rig.turretMotor.C0
	local relative = turretJoint:PointToObjectSpace(aimPoint)
	local yaw = math.atan2(-relative.X, -relative.Z)
	if state.isLimited then
		yaw = math.clamp(yaw, -state.arcRight, state.arcLeft)
	end

	local gunJoint = turretJoint * CFrame.Angles(0, yaw, 0) * state.turretToGunJoint
	local target = gunJoint:PointToObjectSpace(aimPoint)
	local pitch = math.atan2(target.Y, math.sqrt(target.X * target.X + target.Z * target.Z))

	return yaw, math.clamp(pitch, state.minPitch, state.maxPitch)
end

function TurretSolver.step(state: TurretState, desiredYaw: number, desiredPitch: number, deltaTime: number)
	local maxYawStep = state.traverseSpeed * deltaTime
	if state.isLimited then
		state.yaw = math.clamp(state.yaw + math.clamp(desiredYaw - state.yaw, -maxYawStep, maxYawStep), -state.arcRight, state.arcLeft)
	else
		state.yaw = wrapAngle(state.yaw + math.clamp(wrapAngle(desiredYaw - state.yaw), -maxYawStep, maxYawStep))
	end

	local maxPitchStep = state.elevationSpeed * deltaTime
	state.pitch = math.clamp(state.pitch + math.clamp(desiredPitch - state.pitch, -maxPitchStep, maxPitchStep), state.minPitch, state.maxPitch)
end

function TurretSolver.applyAngles(rig: Rig, yaw: number, pitch: number)
	rig.turretMotor.Transform = CFrame.Angles(0, yaw, 0)
	rig.gunMotor.Transform = CFrame.Angles(pitch, 0, 0)
end

function TurretSolver.apply(state: TurretState, rig: Rig)
	TurretSolver.applyAngles(rig, state.yaw, state.pitch)
end

return table.freeze(TurretSolver)
