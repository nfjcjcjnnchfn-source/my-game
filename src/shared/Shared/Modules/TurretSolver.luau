local types = require(script.Parent:WaitForChild("Types"))

type Rig = types.Rig
type TurretState = types.TurretState

local turretSolver = {}

local tau = math.pi * 2

local function wrapAngle(angle: number): number
	return (angle + math.pi) % tau - math.pi
end

turretSolver.wrapAngle = wrapAngle

function turretSolver.new(rig: Rig, config: any): TurretState
	local handling = config.gunHandling
	local arcLeft = math.rad(handling.turretArcLeft)
	local arcRight = math.rad(handling.turretArcRight)

	return {
		yaw = 0,
		pitch = 0,
		yawSpeed = 0,
		pitchSpeed = 0,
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

function turretSolver.solve(state: TurretState, rig: Rig, aimPoint: Vector3): (number, number)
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

local function advance(errorAngle: number, speed: number, limit: number, dt: number): (number, number)
	local acceleration = limit * 5
	local target = math.sign(errorAngle) * math.min(limit, math.sqrt(2 * acceleration * math.abs(errorAngle)))
	local nextSpeed = speed + math.clamp(target - speed, -acceleration * dt, acceleration * dt)
	local delta = (nextSpeed + speed) * 0.5 * dt
	if delta * errorAngle >= 0 and math.abs(delta) >= math.abs(errorAngle) then
		return errorAngle, 0
	end
	return delta, nextSpeed
end

function turretSolver.step(state: TurretState, desiredYaw: number, desiredPitch: number, deltaTime: number)
	if state.locked then
		state.yawSpeed, state.pitchSpeed = 0, 0
		return
	end
	local dt = math.clamp(deltaTime, 0, 0.12)
	local errorYaw = desiredYaw - state.yaw
	if not state.isLimited then errorYaw = wrapAngle(errorYaw) end
	local dy, sy = advance(errorYaw, state.yawSpeed, state.traverseSpeed, dt)
	local dp, sp = advance(desiredPitch - state.pitch, state.pitchSpeed, state.elevationSpeed, dt)
	state.yawSpeed, state.pitchSpeed = sy, sp
	state.yaw = if state.isLimited then math.clamp(state.yaw + dy, -state.arcRight, state.arcLeft) else wrapAngle(state.yaw + dy)
	state.pitch = math.clamp(state.pitch + dp, state.minPitch, state.maxPitch)
end

function turretSolver.applyAngles(rig: Rig, yaw: number, pitch: number)
	rig.turretMotor.Transform = CFrame.Angles(0, yaw, 0)
	rig.gunMotor.Transform = CFrame.Angles(pitch, 0, 0)
end

function turretSolver.apply(state: TurretState, rig: Rig)
	turretSolver.applyAngles(rig, state.yaw, state.pitch)
end

return table.freeze(turretSolver)