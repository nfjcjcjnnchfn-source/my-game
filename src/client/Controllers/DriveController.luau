--!strict

local runService = game:GetService("RunService")
local replicatedStorage = game:GetService("ReplicatedStorage")

local modules = replicatedStorage:WaitForChild("Shared"):WaitForChild("Modules")
local Types = require(modules:WaitForChild("Types"))
local Units = require(modules:WaitForChild("Units"))

type Rig = Types.Rig
type Side = {
	points: { Vector3 },
	offsetX: number,
	count: number,
}

local DriveController = {}

local metersPerStud = Units.metersPerStud
local wattsPerHorsepower = 735.5
local tractionCoefficient = 0.8
local lateralGripCoefficient = 0.9
local coastFactor = 0.35
local brakeFactor = 1
local responseTime = 0.2
local lateralResponseTime = 0.08
local minimumPowerSpeed = 1
local minimumUpright = 0.3

local rig: Rig? = nil
local input: any = nil
local sides: { Side } = {}
local wheelCount = 0
local rayHeight = 0
local rayLength = 0
local sag = 0.5
local dampingRatio = 0.5
local maxForwardSpeed = 0
local maxReverseSpeed = 0
local yawRate = 0
local powerPerKilogram = 0
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

local function buildSide(rootCFrame: CFrame, track: BasePart, chassis: any): Side
	local relative = rootCFrame:ToObjectSpace(track.CFrame)
	local center = relative.Position
	local size = track.Size
	local bottom = center.Y - size.Y * 0.5
	local halfSpan = size.Z * 0.5 * chassis.wheelSpan
	local count = math.max(1, chassis.wheelsPerSide)
	local points = table.create(count)

	for index = 1, count do
		local alpha = if count == 1 then 0.5 else (index - 1) / (count - 1)
		points[index] = Vector3.new(center.X, bottom + chassis.rayHeight, center.Z - halfSpan + alpha * halfSpan * 2)
	end

	return {
		points = points,
		offsetX = center.X,
		count = count,
	}
end

local function clearForces(currentRig: Rig)
	local force = currentRig.driveForce
	local torque = currentRig.driveTorque
	if force then
		force.Force = Vector3.zero
	end
	if torque then
		torque.Torque = Vector3.zero
	end
end

local function step(_time: number, deltaTime: number)
	local currentRig = rig
	if not currentRig or deltaTime <= 0 then
		return
	end

	local root = currentRig.root
	local driveForce = currentRig.driveForce
	local driveTorque = currentRig.driveTorque
	if not driveForce or not driveTorque or root.Anchored then
		return
	end

	local rootCFrame = root.CFrame
	local up = rootCFrame.UpVector
	if up.Y < minimumUpright then
		driveForce.Force = Vector3.zero
		driveTorque.Torque = Vector3.zero
		return
	end

	local forward = rootCFrame.LookVector
	local right = rootCFrame.RightVector
	local mass = root.AssemblyMass
	local centerOfMass = root.AssemblyCenterOfMass
	local linearVelocity = root.AssemblyLinearVelocity
	local angularVelocity = root.AssemblyAngularVelocity
	local gravity = workspace.Gravity

	local wheelMass = mass / wheelCount
	local stiffness = wheelMass * gravity / sag
	local damping = 2 * dampingRatio * math.sqrt(stiffness * wheelMass)
	local restLength = rayHeight + sag
	local rayVector = -up * rayLength
	local tractionAcceleration = tractionCoefficient * gravity
	local lateralAcceleration = lateralGripCoefficient * gravity

	local throttle: number = input.getThrottle()
	local steer: number = input.getSteer()
	local braking: boolean = input.isBraking()
	local baseSpeed = if throttle > 0 then throttle * maxForwardSpeed else throttle * maxReverseSpeed

	local totalForce = Vector3.zero
	local totalTorque = Vector3.zero
	local contactSum = Vector3.zero
	local groundedTotal = 0

	for _, side in sides do
		local grounded = 0
		local sideContact = Vector3.zero

		for _, point in side.points do
			local hit = workspace:Raycast(rootCFrame:PointToWorldSpace(point), rayVector, raycastParams)
			if hit then
				local compression = restLength - hit.Distance
				if compression > 0 then
					local contact = hit.Position
					local arm = contact - centerOfMass
					local pointVelocity = linearVelocity + angularVelocity:Cross(arm)
					local spring = up * math.max(stiffness * compression - damping * pointVelocity:Dot(up), 0)
					totalForce += spring
					totalTorque += arm:Cross(spring)
					grounded += 1
					sideContact += contact
				end
			end
		end

		if grounded > 0 then
			local contact = sideContact / grounded
			local arm = contact - centerOfMass
			local speed = (linearVelocity + angularVelocity:Cross(arm)):Dot(forward)
			local target = if braking then 0 else math.clamp(baseSpeed - steer * yawRate * side.offsetX, -maxReverseSpeed, maxForwardSpeed)

			local limit
			if braking then
				limit = tractionAcceleration * brakeFactor
			elseif math.abs(target) > math.abs(speed) and target * speed >= 0 then
				local powerAcceleration = powerPerKilogram / math.max(math.abs(speed) * metersPerStud, minimumPowerSpeed) / metersPerStud
				limit = math.min(tractionAcceleration, powerAcceleration)
			elseif throttle == 0 and steer == 0 then
				limit = tractionAcceleration * coastFactor
			else
				limit = tractionAcceleration
			end

			local acceleration = math.clamp((target - speed) / responseTime, -limit, limit)
			local drive = forward * (acceleration * mass * 0.5 * grounded / side.count)
			totalForce += drive
			totalTorque += arm:Cross(drive)

			groundedTotal += grounded
			contactSum += sideContact
		end
	end

	if groundedTotal > 0 then
		local contact = contactSum / groundedTotal
		local arm = contact - centerOfMass
		local lateralSpeed = (linearVelocity + angularVelocity:Cross(arm)):Dot(right)
		local lateralLimit = lateralAcceleration * mass * groundedTotal / wheelCount
		local lateral = right * math.clamp(-lateralSpeed * mass / lateralResponseTime, -lateralLimit, lateralLimit)
		totalForce += lateral
		totalTorque += arm:Cross(lateral)
	end

	driveForce.Force = totalForce
	driveTorque.Torque = totalTorque
end

function DriveController.attach(newRig: Rig, config: any)
	DriveController.detach()

	local chassis = config.chassis
	local mobility = config.mobility
	local rootCFrame = newRig.root.CFrame

	sides = {
		buildSide(rootCFrame, newRig.trackL, chassis),
		buildSide(rootCFrame, newRig.trackR, chassis),
	}
	wheelCount = 0
	for _, side in sides do
		wheelCount += side.count
	end

	rayHeight = chassis.rayHeight
	rayLength = chassis.rayHeight + chassis.droop
	sag = chassis.sag
	dampingRatio = chassis.dampingRatio
	maxForwardSpeed = Units.kmhToStuds(mobility.maxForwardSpeed)
	maxReverseSpeed = Units.kmhToStuds(mobility.maxReverseSpeed)
	yawRate = math.rad(mobility.hullTraverseSpeed)
	powerPerKilogram = mobility.specificPower * wattsPerHorsepower / 1000

	raycastParams.FilterDescendantsInstances = { newRig.model }
	rig = newRig
end

function DriveController.detach()
	local currentRig = rig
	rig = nil
	if currentRig then
		clearForces(currentRig)
	end
end

function DriveController.start(inputController: any)
	input = inputController
	runService.Stepped:Connect(step)
end

return DriveController
