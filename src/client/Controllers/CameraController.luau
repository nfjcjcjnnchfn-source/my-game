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
local aimParams = RaycastParams.new()
aimParams.IgnoreWater = true
local target,reference,transition
local initialized = false

local function centerPoint(camera)
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X * 0.5,viewport.Y * 0.5)
	local travel = ray.Direction * 4700
	local hit = workspace:Raycast(ray.Origin,travel,aimParams)
	return hit and hit.Position or ray.Origin + travel
end

local function align(pivot)
	local direction = target - pivot
	local flat = math.sqrt(direction.X * direction.X + direction.Z * direction.Z)
	if flat < 0.01 or direction.Magnitude < 1 then return false end
	yaw = math.atan2(-direction.X,-direction.Z)
	pitch = math.clamp(math.atan2(direction.Y,flat),math.rad(-60),math.rad(28))
	return true
end
local scoped, toggle, revision = false,false,0
local lastLevel, lastZoom = 4,1

function controller.isScoped()
	return scoped
end

function controller.revision()
	return revision
end
local sightOrigin, axis, previousRoot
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
	local instant = toggle and not blocked
	toggle = false
	if instant then
		index = scoped and lastLevel or #levels + lastZoom
		if scoped then distance, boom = levels[index],levels[index] end
	elseif not blocked and scroll ~= 0 then
		index = math.clamp(index + math.sign(scroll), 1, #levels + #zooms)
	end
	local zoom = zooms[index - #levels] or 1
	local scope = zoom > 1
	if scope then lastZoom = index - #levels else lastLevel = index end
	local switching = scope ~= scoped
	local free = mouse:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	if switching or scroll ~= 0 then revision = revision + 1 end
	if switching and initialized then
		target = centerPoint(camera)
		reference = rig.root.Position
		transition = nil
		if not instant then transition = {origin = camera.CFrame.Position,elapsed = 0} end
	end
	scoped = scope
	local fov = math.deg(2 * math.atan(math.tan(math.rad(30)) / zoom))
	camera.FieldOfView = instant and fov or camera.FieldOfView + (fov - camera.FieldOfView) * (1 - math.exp(-22 * dt))
	local dx,dy = 0,0
	if not blocked then
		local delta = input.getLookDelta()
		if delta.Magnitude > 0 then revision = revision + 1 end
		local scale = math.clamp(script:GetAttribute("CameraSensitivity") or 1, 0.1, 4)
		local speed = 0.0031 * scale / zoom
		dx,dy = delta.X * speed,delta.Y * speed
	end
	local root = rig.root
	local base = rig.hull.CFrame * rig.turretMotor.C0
	local pos = root.Position
	local move = previousRoot and pos - previousRoot or Vector3.zero
	previousRoot = pos
	if move.Magnitude > 9 or dt > 0.13 then
		axis, sightOrigin = nil, nil
		if not switching then target,transition = nil,nil end
		height = pos.Y
	end
	axis = follow(axis,base.UpVector,14,dt).Unit
	local advance = Vector3.new(move.X,0,move.Z)
	height = height + (pos.Y - height) * (1 - math.exp(-24 * dt))
	local pivot = Vector3.new(pos.X,height + 9.5,pos.Z)
	if scope then
		local joint = base * rig.turretMotor.Transform * rig.turretMotor.C1:Inverse() * rig.gunMotor.C0
		sightOrigin = follow(sightOrigin and sightOrigin + advance,joint.Position,18,dt)
		pivot = sightOrigin
		distance,boom = 24,24
	else
		sightOrigin = nil
	end
	if target and not switching and not transition and (pos - reference).Magnitude > 0.35 then
		target = nil
	end
	if target and not align(pivot) then target,transition = nil,nil end
	if dx ~= 0 or dy ~= 0 then
		if not transition then target = nil end
		yaw = yaw - dx
		pitch = math.clamp(pitch - dy,math.rad(-60),math.rad(28))
	end
	if scope and not free then limitScope(axis) end
	local rotation = CFrame.fromEulerAnglesYXZ(pitch,yaw,0)
	if transition and (dx ~= 0 or dy ~= 0) then
		target = pivot + rotation.LookVector * (target - pivot).Magnitude
		transition.release = true
	end
	local origin = pivot
	if not scope then
		distance = distance + (levels[index] - distance) * (1 - math.exp(-15 * dt))
		local hit = workspace:Spherecast(pivot,0.65,-rotation.LookVector * distance,params)
		local limit = hit and math.max(0.1,hit.Distance - 0.18) or distance
		boom = math.min(limit,boom + (limit - boom) * (1 - math.exp(-12 * dt)))
		origin = pivot - rotation.LookVector * boom
	end
	if transition then
		transition.elapsed = transition.elapsed + dt
		local t = math.min(1,transition.elapsed / 0.14)
		if t < 1 then
			local from = transition.origin
			local at = from:Lerp(origin,t * t * (3 - 2 * t))
			local sight = target - at
			if sight.Magnitude > 1 and sight.Unit:Dot(rotation.LookVector) > 0.95 then
				local clip = workspace:Raycast(pivot,at - pivot,params)
				if not clip then
					origin = at
					rotation = CFrame.lookAt(Vector3.zero,sight)
				else
					transition = nil
				end
			else
				transition = nil
			end
		else
			if transition.release then target = nil end
			transition = nil
		end
	end
	local focus = scope and origin + rotation.LookVector * 100 or pivot
	visibility(scope or (origin - pivot).Magnitude < (hidden and 14 or 11))
	initialized = true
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
	aimParams.FilterDescendantsInstances = {rig.model}
	local look = rig.root.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	index, distance, boom, height, kick, pitch = 4, 48, 48, rig.root.Position.Y, 0, math.rad(-12)
end

function controller.detach()
	initialized = false
	target,reference,transition = nil,nil,nil
	aimParams.FilterDescendantsInstances = {}
	scoped,toggle = false,false
	lastLevel,lastZoom = 4,1
	visibility(false)
	rig = nil
	sightOrigin, axis, previousRoot = nil, nil, nil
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
	mouse.InputBegan:Connect(function(event,processed)
		if processed or not rig or input.blocked() then return end
		if event.KeyCode == Enum.KeyCode.LeftShift or event.KeyCode == Enum.KeyCode.RightShift then
			toggle = true
		end
	end)
	run:BindToRenderStep("VehicleCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return controller