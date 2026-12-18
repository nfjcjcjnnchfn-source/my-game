local run = game:GetService("RunService")
local mouse = game:GetService("UserInputService")
local controller = {}
local input, rig, previous
local yaw, pitch, height, kick, index, distance, boom, hidden
local levels = {76, 66, 56, 48, 41, 35, 29, 24}
local zooms = {2, 4, 8}
local params = RaycastParams.new()
params.IgnoreWater = true
params.RespectCanCollide = true
local saved = {}
local stable, sightOrigin, axis, previousRoot
local function follow(previous, target, rate, dt)
	if not previous or (target - previous).Magnitude > 9 then return target end
	return previous:Lerp(target,1 - math.exp(-rate * dt))
end
local minimum, maximum = math.rad(-10), math.rad(12)
local configs = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Configs"):WaitForChild("Vehicles")

local function limitScope(up)
	local horizontal = -up.X * math.sin(yaw) - up.Z * math.cos(yaw)
	local magnitude = math.sqrt(horizontal * horizontal + up.Y * up.Y)
	if up.Y < 0.32 then return end
	local offset = math.atan2(horizontal,up.Y)
	local lower = math.asin(math.clamp(math.sin(minimum) / magnitude,-1,1)) - offset
	local upper = math.asin(math.clamp(math.sin(maximum) / magnitude,-1,1)) - offset
	pitch = math.clamp(pitch,lower,upper)
end

local function visibility(value)
	if hidden == value then return end
	hidden = value
	if value then
		for _, part in ipairs(rig.model:GetDescendants()) do
			if part:IsA("BasePart") and part.Transparency < 1 then
				saved[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
	else
		for part, old in pairs(saved) do
			if part.Parent then part.LocalTransparencyModifier = old end
		end
		table.clear(saved)
	end
end

local function update(dt)
	local camera = workspace.CurrentCamera
	if not rig or not camera then return end
	local blocked = input.blocked()
	mouse.MouseIconEnabled = blocked
	mouse.MouseBehavior = blocked and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
	camera.CameraType = Enum.CameraType.Scriptable
	local scroll = input.consumeZoom()
	if not blocked and scroll ~= 0 then
		index = math.clamp(index + math.sign(scroll), 1, #levels + #zooms)
	end
	local zoom = zooms[index - #levels] or 1
	local scope = zoom > 1
	local fov = math.deg(2 * math.atan(math.tan(math.rad(30)) / zoom))
	camera.FieldOfView = camera.FieldOfView + (fov - camera.FieldOfView) * (1 - math.exp(-22 * dt))
	if not blocked then
		local delta = input.getLookDelta()
		local scale = math.clamp(script:GetAttribute("CameraSensitivity") or 1, 0.1, 4)
		local speed = 0.0031 * scale / zoom
		yaw = yaw - delta.X * speed
		pitch = math.clamp(pitch - delta.Y * speed, math.rad(-60), math.rad(28))
	end
	local root = rig.root
	local base = rig.hull.CFrame * rig.turretMotor.C0
	local pos = root.Position
	local move = previousRoot and pos - previousRoot or Vector3.zero
	previousRoot = pos
	if move.Magnitude > 9 or dt > 0.13 then
		stable, axis, sightOrigin = nil, nil, nil
		height = pos.Y
	end
	axis = follow(axis,base.UpVector,14,dt).Unit
	if scope and not mouse:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		limitScope(axis)
	end
	local velocity = root.AssemblyLinearVelocity
	local advance = Vector3.new(velocity.X,0,velocity.Z) * math.min(dt,0.05)
	stable = follow(stable and stable + advance,pos,20,dt)
	height = height + (pos.Y - height) * (1 - math.exp(-9 * dt))
	local rotation = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
	local focus = Vector3.new(stable.X, height + 9.5, stable.Z)
	local origin
	if scope then
		local joint = base * rig.turretMotor.Transform * rig.turretMotor.C1:Inverse() * rig.gunMotor.C0
		sightOrigin = follow(sightOrigin and sightOrigin + advance,joint.Position,18,dt)
		origin = sightOrigin
		focus = origin + rotation.LookVector * 100
		distance, boom = 24, 24
	else
		sightOrigin = nil
		distance = distance + (levels[index] - distance) * (1 - math.exp(-15 * dt))
		local hit = workspace:Spherecast(focus, 0.65, -rotation.LookVector * distance, params)
		local limit = hit and math.max(0.1, hit.Distance - 0.18) or distance
		boom = math.min(limit, boom + (limit - boom) * (1 - math.exp(-12 * dt)))
		origin = focus - rotation.LookVector * boom
	end
	visibility(scope or boom < (hidden and 14 or 11))
	camera.CFrame = CFrame.new(origin) * rotation * CFrame.Angles(kick * 0.014 / zoom, 0, kick * 0.002 / zoom)
	camera.Focus = CFrame.new(focus)
	kick = kick * math.exp(-11 * dt)
end

function controller.kick()
	kick = 1
end

function controller.attach(newRig)
	controller.detach()
	rig = newRig
	local module = configs:FindFirstChild(rig.vehicleId)
	if module then
		local settings = require(module).gunHandling
		minimum, maximum = math.rad(settings.minElevation), math.rad(settings.maxElevation)
	end
	local camera = workspace.CurrentCamera
	previous = {mouse.MouseIconEnabled, mouse.MouseBehavior, camera.CameraType, camera.FieldOfView}
	params.FilterDescendantsInstances = {rig.model}
	local look = rig.root.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	index, distance, boom, height, kick, pitch = 4, 48, 48, rig.root.Position.Y, 0, math.rad(-12)
end

function controller.detach()
	visibility(false)
	rig = nil
	stable, sightOrigin, axis, previousRoot = nil, nil, nil, nil
	params.FilterDescendantsInstances = {}
	if previous then
		mouse.MouseIconEnabled = previous[1]
		mouse.MouseBehavior = previous[2]
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = previous[3]
			camera.FieldOfView = previous[4]
		end
		previous = nil
	end
end

function controller.start(controls)
	input = controls
	run:BindToRenderStep("VehicleCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return controller