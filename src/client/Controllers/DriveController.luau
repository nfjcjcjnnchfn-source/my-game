local run = game:GetService("RunService")
local units = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("Units"))
local gear = require(script.Parent:WaitForChild("GearMotion"))
local travel = {}
local fitWeight, lastMean = 0, nil
local drive = {}
local input, rig, chassis, mobility
local points, normals, depths = {}, {}, {}
local hits = {}
local params = RaycastParams.new()
params.IgnoreWater = true
params.RespectCanCollide = true
local throttle, steering, span, halfWidth, power, forwardLimit, reverseLimit, turnLimit
local parkPosition, parkHeading, groundAxis
local zero = Vector3.zero
local grip = {
	[Enum.Material.Mud] = 0.61,
	[Enum.Material.Sand] = 0.74,
	[Enum.Material.Snow] = 0.66,
	[Enum.Material.Ice] = 0.24,
	[Enum.Material.Glacier] = 0.32,
	[Enum.Material.LeafyGrass] = 0.87,
	[Enum.Material.Grass] = 0.89,
	[Enum.Material.Ground] = 0.9
}

local brakeLoad = 0
local function clear()
	brakeLoad = 0
	groundAxis, lastMean, fitWeight = nil, nil, 0
	parkPosition = nil
	if rig.driveForce then rig.driveForce.Force = zero end
	if rig.driveTorque then rig.driveTorque.Torque = zero end
end

local function step(dt)
	if not rig or dt <= 0 then return end
	dt = math.min(dt,1/15)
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
	local damping = 2 * math.max(0.8,chassis.dampingRatio) * frequency
	local stability = 1 / (1 + damping * math.max(0, dt - 1/60))
	local ray = -up * (chassis.rayHeight + chassis.droop + 1.25)
	local rest = chassis.rayHeight + chassis.sag + 1.25
	local sum, moment, arms = zero, zero, zero
	local load, adhesion, left, right = 0, 0, 0, 0
	local axis, contacts = zero, 0
	local turning = math.clamp(math.abs(omega:Dot(up)) / turnLimit,0,1)
	local slow = math.clamp(1 - velocity.Magnitude / 14,0,1)
	local pivot = turning * slow
	local depthBlend = 1 - math.exp(-dt * (49 - 25 * pivot))
	local pitchRate = omega - up * omega:Dot(up)
	local blend = 1 - math.exp(-dt * (24 - 12 * pivot))
	for i, point in ipairs(points) do
		local hit = workspace:Raycast(cf:PointToWorldSpace(point), ray, params)
		local valid = hit and hit.Normal:Dot(up) > 0.42 and hit.Normal.Y > 0.36
		local offset = valid and math.clamp(rest-chassis.sag-hit.Distance,-0.55,0.65) or -0.55
		travel[i] = math.abs(offset)<0.006 and 0 or offset
		if valid and hit.Distance < rest then
			local depth = rest-hit.Distance
			if hit.Instance == workspace.Terrain and depths[i] then
				local rate = (velocity+pitchRate:Cross(hit.Position-center)):Dot(up)
				local predicted = depths[i]-rate*dt
				depth = math.max(0,depth-math.clamp((depth-predicted)*(1-depthBlend),-0.13,0.13))
			end
			depths[i] = depth
			hits[i] = hit
			local normal = hit.Normal
			if hit.Instance == workspace.Terrain and normals[i] then
				normal = normals[i]:Lerp(normal,blend).Unit
			end
			normals[i] = normal
			axis = axis + normal
			contacts = contacts + 1
		else
			hits[i], normals[i], depths[i] = nil, nil, nil
		end
	end
	if contacts == 0 then
		clear()
		return
	end
	local plane = axis.Unit
	local fitted = false
	local desiredUp = plane
	local mean = 0
	local peak = 0
	if contacts >= 6 then
		local x,z,y,xx,zz,xz,xy,zy = 0,0,0,0,0,0,0,0
		for i, point in ipairs(points) do
			local hit = hits[i]
			if hit then
				local a,b = point.X,point.Z
				local c = depths[i]
				peak = math.max(peak,c)
				x,z,y = x+a,z+b,y+c
				xx,zz,xz = xx+a*a,zz+b*b,xz+a*b
				xy,zy = xy+a*c,zy+b*c
			end
		end
		local inv = 1 / contacts
		xx,zz,xz = xx-x*x*inv,zz-z*z*inv,xz-x*z*inv
		xy,zy = xy-x*y*inv,zy-z*y*inv
		local det = xx*zz-xz*xz
		if det > 0.24 * (contacts*halfWidth*span)^2 * 0.33 and zz > contacts*span*span*0.14 then
			local sx,sz = (xy*zz-zy*xz)/det,(zy*xx-xy*xz)/det
			mean = (y-sx*x-sz*z)*inv
			local right = cf.LookVector:Cross(up)
			local measured = (up-right*sx+cf.LookVector*sz).Unit
			if measured.Y > 0.48 and measured:Dot(plane) > 0.8 and mean > 0.05 then
				local gain = 1 - math.exp(-dt * (6 - 3.4*pivot + math.min(8,velocity.Magnitude * 0.21)))
				groundAxis = groundAxis and groundAxis:Lerp(measured,gain).Unit or measured
				desiredUp = groundAxis
				fitted = true
			end
		end
	end
	local confidence = fitted and math.clamp((contacts-5)/8,0,1) or 0
	if fitted then
		if not lastMean then fitWeight = confidence end
		lastMean = mean
	elseif lastMean and contacts >= 5 and groundAxis:Dot(plane)>0.8 then
		desiredUp = groundAxis
		mean = math.max(0,lastMean-velocity:Dot(desiredUp)*dt)
		lastMean = mean
	else
		fitWeight = 0
	end
	fitWeight = fitWeight+(confidence-fitWeight)*(1-math.exp(-dt*(fitted and 14 or 25)))
	fitWeight = math.min(fitWeight,math.clamp((contacts-4)/5,0,1))
	if fitWeight < 0.002 then
		fitWeight,groundAxis,lastMean = 0,nil,nil
	end
	fitted = fitWeight>0
	local tilt = omega - plane * omega:Dot(plane)
	for i, point in ipairs(points) do
		local hit = hits[i]
		if hit then
			local normal = normals[i]
			local arm = hit.Position - center
			local compression = depths[i]
			local speed = (velocity + tilt:Cross(arm)):Dot(plane)
			if hit.Instance == workspace.Terrain then
				normal = normal:Lerp(plane,0.65 + 0.28 * pivot).Unit
			else
				depths[i] = nil
			end
			local spring = gravity * compression / chassis.sag
			local support = share * math.clamp(spring - damping * speed * stability, 0, 3.8 * gravity)
			local force = normal:Lerp(up,0.18).Unit * support
			sum = sum + force
			moment = moment + arm:Cross(force)
			arms = arms + arm * support
			load = load + support
			adhesion = adhesion + support * (grip[hit.Material] or 1)
			if point.X < 0 then left = left + support else right = right + support end
		end
	end
	if fitted and load > 0.001 then
		local oldLoad = load
		local normalSpeed = velocity:Dot(desiredUp)
		local errorHeight = (mean - chassis.sag * desiredUp.Y) * up:Dot(desiredUp)
		local response = math.min(9-2.8*pivot,0.5/dt)
		local correction = (response^2 * errorHeight - 2*response * normalSpeed) / (1 + response*dt)^2
		local bump = math.clamp(peak - 1.02,0,0.65)
		local support = gravity * desiredUp.Y + correction + bump * 45
		local goalLoad = mass * math.clamp(support,0,gravity * 2.8)
		load = oldLoad+(goalLoad-oldLoad)*fitWeight
		if load <= 0.001 then
			clear()
			return
		end
		local ratio = load / oldLoad
		left,right,adhesion,arms = left*ratio,right*ratio,adhesion*ratio,arms*ratio
		sum = sum:Lerp(desiredUp * goalLoad,fitWeight)
		local right = cf.LookVector:Cross(up)
		local errorAxis = up:Cross(desiredUp)
		local tiltRate = omega - desiredUp * omega:Dot(desiredUp)
		local rate = math.min(6.6-1.6*pivot,0.46/dt)
		local alpha = (errorAxis * (rate*rate) - tiltRate * (2*rate)) / (1+rate*dt)^2
		local pitch = math.clamp(alpha:Dot(right),-3.8,3.8)
		local roll = math.clamp(alpha:Dot(cf.LookVector),-4.5,4.5)
		local angular = right * (pitch * span * span * 0.51) + cf.LookVector * (roll * halfWidth * halfWidth * 0.69)
		moment = moment:Lerp(angular * (mass * math.min(1,goalLoad/weight)),fitWeight)
	end
	local brake = input.isBraking() or rig.model:GetAttribute("TrackLBroken")==true or rig.model:GetAttribute("TrackRBroken")==true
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
		local requested = (target - speed) / math.max(0.28, 2 * dt) + gravity * front.Y
		if gas ~= 0 and requested * speed > 0 then
			limit = math.min(limit, power / math.max(math.abs(speed),3))
		end
		local accel = math.clamp(requested,-limit,limit)
		local lateral = math.clamp(-velocity:Dot(side) / math.max(0.13, 2 * dt) + gravity * side.Y, -capacity * 0.9, capacity * 0.9)
		local yaw = omega:Dot(normal)
		local desired = -steering * math.min(turnLimit, 0.68 * capacity / math.max(1, math.abs(speed)))
		local balance = 2 * math.min(left, right) / load
		local inertia = (span * span + halfWidth * halfWidth) / 3
		local differential = math.clamp((desired - yaw) * inertia / (halfWidth * math.max(0.27 + pivot * 0.045, dt * 2)), -capacity * 0.8, capacity * 0.8) * balance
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
		local stabilizer = (1-fitWeight) * math.min(1,load/weight) * balance
		moment = moment - tiltRate * (mass * halfWidth * halfWidth * (0.72 + 0.65 * pivot) * stabilizer)
		local demand = math.sqrt((math.abs(accel) + math.abs(differential))^2 + lateral^2)
		local scale = math.min(1, capacity / math.max(0.001, demand))
		local traction = (front * accel + side * lateral) * (mass * scale)
		local lever = arms / load
		local depth = math.clamp(-lever:Dot(normal), 0, 4) * (1-0.82*fitWeight)
		local deceleration = -accel * scale * math.clamp(speed / 2.5,-1,1)
		local targetLoad = fitted and gas * speed <= 0 and math.clamp(deceleration / gravity,0,1) or 0
		local response = targetLoad > brakeLoad and 10 or 6
		brakeLoad = brakeLoad + (targetLoad - brakeLoad) * (1 - math.exp(-response * dt))
		if fitted and accel * speed < 0 then
			local extra = math.min(0.23,depth * 0.42) * brakeLoad * fitWeight
			moment = moment + (-normal * extra):Cross(front * (mass * accel * scale))
		end
		sum = sum + traction
		moment = moment + (-normal * depth):Cross(traction) + normal * (mass * halfWidth * differential * scale)
	else
		brakeLoad = 0
		parkPosition = nil
	end
	rig.driveForce.Force = sum
	rig.driveTorque.Torque = moment
end

function drive.detach()
	if rig then clear() end
	rig = nil
	gear.setDriver(nil,nil)
	table.clear(travel)
	table.clear(points)
	table.clear(hits)
	table.clear(normals)
	table.clear(depths)
	params.FilterDescendantsInstances = {}
end

local function monitor(vehicle)
	if not run:IsStudio() or script:GetAttribute("Diagnostics") ~= true then return end
	local root, hull = vehicle.root, vehicle.hull
	local relative = root.CFrame:ToObjectSpace(hull.CFrame)
	local previous = root.AssemblyLinearVelocity
	local seconds, peakVertical, peakTilt, peakShift, peakAngle, peakStep = 0,0,0,0,0,0
	local connection
	connection = run.PostSimulation:Connect(function(dt)
		if rig ~= vehicle or not root.Parent or script:GetAttribute("Diagnostics") ~= true then
			connection:Disconnect()
			return
		end
		local cf = root.CFrame
		local velocity = root.AssemblyLinearVelocity
		local angular = cf:VectorToObjectSpace(root.AssemblyAngularVelocity)
		local delta = relative:ToObjectSpace(cf:ToObjectSpace(hull.CFrame))
		local _, angle = delta:ToAxisAngle()
		peakShift = math.max(peakShift,delta.Position.Magnitude)
		peakAngle = math.max(peakAngle,math.abs(math.deg(angle)))
		peakVertical = math.max(peakVertical,math.abs(velocity.Y-previous.Y))
		peakTilt = math.max(peakTilt, math.deg(math.sqrt(angular.X^2+angular.Z^2)))
		peakStep = math.max(peakStep,dt)
		previous = velocity
		seconds = seconds + dt
		if seconds >= 2 then
			print(string.format("[GB140] speed=%.1f km/h  step=%.1f ms  verticalDelta=%.3f  tilt=%.2f deg/s  HullShift=%.5f  HullAngle=%.4f",units.studsToKmh(velocity.Magnitude),peakStep*1000,peakVertical,peakTilt,peakShift,peakAngle))
			seconds, peakVertical, peakTilt, peakShift, peakAngle, peakStep = 0,0,0,0,0,0
		end
	end)
end

function drive.attach(newRig, config)
	drive.detach()
	rig, chassis, mobility = newRig, config.chassis, config.mobility
	throttle, steering = 0, 0
	if rig.model:GetAttribute("VehicleId")=="GB140_Champion" then
		halfWidth,span = gear.layout(rig,points,chassis.rayHeight+1.25)
		gear.setDriver(rig.model,travel)
	else
		for _, track in ipairs({rig.trackL, rig.trackR}) do
			local offset = rig.root.CFrame:PointToObjectSpace(track.Position)
			halfWidth = math.max(1, math.abs(offset.X))
			span = track.Size.Z * 0.5 * chassis.wheelSpan
			for i = 0, chassis.wheelsPerSide - 1 do
				local z = span * (2 * i / (chassis.wheelsPerSide - 1) - 1)
				table.insert(points, offset + Vector3.new(0, chassis.rayHeight + 1.25 - track.Size.Y * 0.5, z))
			end
		end
	end
	forwardLimit = units.kmhToStuds(mobility.maxForwardSpeed)
	reverseLimit = units.kmhToStuds(mobility.maxReverseSpeed)
	turnLimit = math.rad(mobility.hullTraverseSpeed)
	power = mobility.specificPower * 0.7355 / units.metersPerStud^2
	params.FilterDescendantsInstances = {rig.model}
	monitor(rig)
end

function drive.start(controller)
	input = controller
	gear.start()
	run.PreSimulation:Connect(step)
end

return drive