local run = game:GetService("RunService")
local units = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("Units"))
local drive = {}
local input, rig, chassis, mobility
local points, normals, depths = {}, {}, {}
local params = RaycastParams.new()
params.IgnoreWater = true
params.RespectCanCollide = true
local throttle, steering, span, halfWidth, power, forwardLimit, reverseLimit, turnLimit
local parkPosition, parkHeading
local zero = Vector3.zero
local grip = {
	[Enum.Material.Mud] = 0.61,
	[Enum.Material.Sand] = 0.74,
	[Enum.Material.Snow] = 0.66,
	[Enum.Material.Ice] = 0.24,
	[Enum.Material.Glacier] = 0.32,
	[Enum.Material.Grass] = 0.89,
	[Enum.Material.Ground] = 0.9
}

local function clear()
	parkPosition = nil
	if rig.driveForce then rig.driveForce.Force = zero end
	if rig.driveTorque then rig.driveTorque.Torque = zero end
end

local function step(dt)
	if not rig or dt <= 0 then return end
	local root = rig.root
	local cf = root.CFrame
	local up = cf.UpVector
	if root.Anchored or up.Y < 0.32 or not rig.driveForce or not rig.driveTorque then
		clear()
		return
	end
	local mass = root.AssemblyMass
	local center = root.AssemblyCenterOfMass
	local velocity = root.AssemblyLinearVelocity
	local omega = root.AssemblyAngularVelocity
	local gravity = workspace.Gravity
	local weight = mass * gravity
	local share = mass / #points
	local frequency = math.sqrt(gravity / chassis.sag)
	local damping = 2 * math.max(0.79,chassis.dampingRatio) * frequency
	local stability = 1 / (1 + damping * math.max(0, dt - 1/60))
	local ray = -up * (chassis.rayHeight + chassis.droop + 1.25)
	local rest = chassis.rayHeight + chassis.sag + 1.25
	local sum, moment, arms = zero, zero, zero
	local blend = 1 - math.exp(-dt * 21)
	local roughness = math.clamp(velocity.Magnitude * 0.4 + omega.Magnitude * 6, 0, 15)
	local depthBlend = 1 - math.exp(-dt * (38 + roughness))
	local load, adhesion, left, right = 0, 0, 0, 0
	for i, point in ipairs(points) do
		local hit = workspace:Raycast(cf:PointToWorldSpace(point), ray, params)
		if not hit then normals[i], depths[i] = nil, nil end
		if hit then
			local compression = rest - hit.Distance
			local alignment = hit.Normal:Dot(up)
			if compression > 0 and alignment > 0.42 and hit.Normal.Y > 0.36 then
				local arm = hit.Position - center
				local normal = hit.Normal
				if hit.Instance == workspace.Terrain then
					if normals[i] then normal = normals[i]:Lerp(normal, blend).Unit end
					if depths[i] then
						local change = compression - depths[i]
						compression = compression - math.clamp(change * (1 - depthBlend),-0.085,0.085)
					end
					depths[i] = compression
				else
					depths[i] = nil
				end
				normals[i] = normal
				local speed = (velocity + omega:Cross(arm)):Dot(normal)
				local spring = gravity * compression / chassis.sag
				local support = share * math.clamp(spring - damping * speed * stability, 0, 3.8 * gravity)
				normal = normal:Lerp(up, 0.24).Unit
				local force = normal * support
				sum = sum + force
				moment = moment + arm:Cross(force)
				arms = arms + arm * support
				load = load + support
				adhesion = adhesion + support * (grip[hit.Material] or 1)
				if point.X < 0 then left = left + support else right = right + support end
			else
				normals[i], depths[i] = nil, nil
			end
		end
	end
	local brake = input.isBraking()
	local gas = brake and 0 or input.getThrottle()
	local steer = brake and 0 or input.getSteer()
	throttle = throttle + (gas - throttle) * (1 - math.exp(-dt * (gas == 0 and 10 or 4)))
	steering = steering + (steer - steering) * (1 - math.exp(-dt * (steer == 0 and 7 or 4.2)))
	if load > 0.001 then
		local normal = sum.Unit
		local side = cf.LookVector:Cross(normal).Unit
		local front = normal:Cross(side)
		local speed = velocity:Dot(front)
		local friction = adhesion / load
		local capacity = math.min(1, load / weight) * friction * gravity
		local target = throttle * (throttle >= 0 and forwardLimit or reverseLimit)
		local limit = capacity * 0.8
		if brake or gas == 0 then
			target = 0
			limit = capacity * (brake and 0.94 or 0.24 + 0.16 * (1 - friction))
		elseif speed * gas >= 0 and math.abs(target) > math.abs(speed) then
			limit = math.min(limit * (0.32 + 0.68 * math.abs(throttle)), power / math.max(math.abs(speed), 3))
		end
		local hold = math.clamp(1 - math.abs(speed) / 3, 0, 1)
		if gas == 0 then limit = math.max(limit, capacity * math.max(hold * 0.88, brake and 0.94 or 0.38)) end
		local accel = math.clamp((target - speed) / math.max(0.21, 2 * dt) + gravity * front.Y * (gas == 0 and 1 or 0.55), -limit, limit)
		local lateral = math.clamp(-velocity:Dot(side) / math.max(0.13, 2 * dt) + gravity * side.Y, -capacity * 0.9, capacity * 0.9)
		local yaw = omega:Dot(normal)
		local desired = -steering * math.min(turnLimit, 0.68 * capacity / math.max(1, math.abs(speed)))
		local balance = 2 * math.min(left, right) / load
		local inertia = (span * span + halfWidth * halfWidth) / 3
		local differential = math.clamp((desired - yaw) * inertia / (halfWidth * math.max(0.27, dt * 2)), -capacity * 0.8, capacity * 0.8) * balance
		local cancellation = math.clamp(-moment:Dot(normal) / (mass * halfWidth),-0.23 * capacity,0.23 * capacity)
		differential = math.clamp(differential + cancellation * balance,-capacity * 0.85,capacity * 0.85)
		local tangent = velocity - normal * velocity:Dot(normal)
		local canHold = gas == 0 and steer == 0 and balance > 0.23 and load > weight * 0.48
			and gravity * math.sqrt(math.max(0,1-normal.Y^2)) < capacity * 0.91
		if not canHold or tangent.Magnitude > 1.65 or math.abs(yaw) > 0.21 then
			parkPosition = nil
		elseif not parkPosition and tangent.Magnitude < 0.62 and math.abs(yaw) < 0.065 then
			parkPosition, parkHeading = center, front
		end
		if parkPosition then
			local offset = parkPosition - center
			local heading = front:Cross(parkHeading):Dot(normal)
			if offset.Magnitude > 0.85 or front:Dot(parkHeading) < 0.99 then
				parkPosition = nil
			else
				local gain = math.min(13,0.65/dt)
				local spring = gain * gain * 0.24
				accel = gravity * front.Y + offset:Dot(front) * spring - speed * gain
				lateral = gravity * side.Y + offset:Dot(side) * spring - velocity:Dot(side) * gain
				local counter = inertia * (heading * spring - yaw * gain) - moment:Dot(normal) / mass
				differential = math.clamp(counter / halfWidth, -capacity * balance, capacity * balance)
			end
		end
		local tiltRate = omega - normal * yaw
		local stabilizer = math.min(1,load/weight) * balance
		moment = moment - tiltRate * (mass * halfWidth * halfWidth * 0.72 * stabilizer)
		local demand = math.sqrt((math.abs(accel) + math.abs(differential))^2 + lateral^2)
		local scale = math.min(1, capacity / math.max(0.001, demand))
		local traction = (front * accel + side * lateral) * (mass * scale)
		local lever = arms / load
		local depth = math.clamp(-lever:Dot(normal), 0, 4)
		sum = sum + traction
		moment = moment + (-normal * depth):Cross(traction) + normal * (mass * halfWidth * differential * scale)
	else
		parkPosition = nil
	end
	rig.driveForce.Force = sum
	rig.driveTorque.Torque = moment
end

function drive.detach()
	if rig then clear() end
	rig = nil
	table.clear(points)
	table.clear(normals)
	table.clear(depths)
	params.FilterDescendantsInstances = {}
end

function drive.attach(newRig, config)
	drive.detach()
	rig, chassis, mobility = newRig, config.chassis, config.mobility
	throttle, steering = 0, 0
	for _, track in ipairs({rig.trackL, rig.trackR}) do
		local offset = rig.root.CFrame:PointToObjectSpace(track.Position)
		halfWidth = math.max(1, math.abs(offset.X))
		span = track.Size.Z * 0.5 * chassis.wheelSpan
		for i = 0, chassis.wheelsPerSide - 1 do
			local z = span * (2 * i / (chassis.wheelsPerSide - 1) - 1)
			table.insert(points, offset + Vector3.new(0, chassis.rayHeight + 1.25 - track.Size.Y * 0.5, z))
		end
	end
	forwardLimit = units.kmhToStuds(mobility.maxForwardSpeed)
	reverseLimit = units.kmhToStuds(mobility.maxReverseSpeed)
	turnLimit = math.rad(mobility.hullTraverseSpeed)
	power = mobility.specificPower * 0.7355 / units.metersPerStud^2
	params.FilterDescendantsInstances = {rig.model}
end

function drive.start(controller)
	input = controller
	run.PreSimulation:Connect(step)
end

return drive