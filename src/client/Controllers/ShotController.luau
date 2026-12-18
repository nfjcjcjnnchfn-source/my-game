local run = game:GetService("RunService")
local debris = game:GetService("Debris")
local tweens = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local net = require(shared:WaitForChild("Net"))
local assets = shared:WaitForChild("ChampionAssets")
local crosshair = assets:WaitForChild("Crosshair")
local cameraController = require(script.Parent:WaitForChild("CameraController"))
local player = game:GetService("Players").LocalPlayer
local controller = {}
local own, gui, input, fireEvent
local tracks, tracers = {}, {}
local elapsed, lastRequest = 0, -1
local metal = {
	[Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true,
	[Enum.Material.CorrodedMetal] = true, [Enum.Material.Foil] = true
}

local turret = require(script.Parent:WaitForChild("TurretController"))
local center = Vector2.new(0.5,0.5)
local middle = UDim2.fromScale(0.5,0.5)
local circle, line, dot, diameter, targetBloom, currentBloom, nextReady, busy
local green = Color3.fromRGB(141,222,70)
local red = Color3.fromRGB(245,72,52)

local function round(frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,1500)
	corner.Parent = frame
end

local function stroke(frame, color, transparency)
	local edge = Instance.new("UIStroke")
	edge.Color = color
	edge.Transparency = transparency
	edge.Parent = frame
	return edge
end

local function createCircle(marker)
	local ring = Instance.new("Frame")
	ring.Name = "DispersionCircle"
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	ring.AnchorPoint = center
	ring.Position = middle
	ring.Size = UDim2.fromOffset(60,60)
	ring.ZIndex = 1
	round(ring)
	line = stroke(ring,green,0.07)
	marker.Size = UDim2.fromOffset(56,64)
	marker.ScaleType = Enum.ScaleType.Fit
	marker.AnchorPoint = Vector2.new(0.5,marker.Image == "" and 0.5 or 1/3)
	marker.Position = middle
	marker.ZIndex = 3
	marker.Parent = ring
	ring.Parent = gui
	local template = assets:FindFirstChild("CenterDot")
	dot = Instance.new("ImageLabel")
	dot.Name = "CenterDot"
	dot.Position = middle
	dot.AnchorPoint = center
	dot.BackgroundTransparency = 1
	dot.BorderSizePixel = 0
	dot.ZIndex = 5
	dot.ScaleType = Enum.ScaleType.Fit
	dot.Size = UDim2.fromOffset(14,14)
	dot.Parent = gui
	local image = dot
	task.spawn(function()
		local source = template or assets:WaitForChild("CenterDot",8)
		if dot ~= image then return end
		if not source or not source:IsA("ImageLabel") or source.Image == "" then
			warn("Champion V6: set ReplicatedStorage.Shared.ChampionAssets.CenterDot.Image before Play")
			return
		end
		image.Image = source.Image
		image.ImageColor3 = source.ImageColor3
		image.ImageTransparency = source.ImageTransparency
		image.ImageRectOffset = source.ImageRectOffset
		image.ImageRectSize = source.ImageRectSize
		if source.Size.X.Scale == 0 and source.Size.X.Offset > 0 and source.Size.Y.Offset > 0 then
			image.Size = source.Size
		end
		local ok, err = pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({image})
		end)
		if dot == image and (not ok or not image.IsLoaded) then
			warn("Champion V6: CenterDot failed to load",source.Image,err or "Check image ID and permissions")
		end
	end)
	circle, diameter, targetBloom, currentBloom, nextReady, busy = ring, 60, 0, 0, 0, nil
end

local function aim(dt)
	if not gui or not circle or not own then return end
	local enabled = not input.blocked()
	if gui.Enabled ~= enabled then gui.Enabled = enabled end
	local camera = workspace.CurrentCamera
	local state = turret.getState()
	if not enabled or not camera or not state then return end
	local now = workspace:GetServerTimeNow()
	local blocked = (own.model:GetAttribute("Ammo") or 1) <= 0 or math.max(nextReady,own.model:GetAttribute("ReloadEnd") or 0) > now
	if blocked ~= busy then
		busy = blocked
		line.Color = blocked and red or green
	end
	currentBloom = currentBloom + (targetBloom - currentBloom) * (1 - math.exp(-dt * 15))
	local rig = own.rig
	local joint = rig.hull.CFrame * rig.turretMotor.C0 * CFrame.Angles(0,state.yaw,0)
		* state.turretToGunJoint * CFrame.Angles(state.pitch,0,0)
	local muzzle = joint * state.muzzleOffset
	local range = math.clamp((turret.getAimPoint() - joint.Position).Magnitude - state.barrelLength, 0, state.maxRange)
	local time = range / state.speed
	local point = muzzle.Position + muzzle.LookVector * range - Vector3.yAxis * (0.5 * workspace.Gravity * time * time)
	local projected, visible = camera:WorldToViewportPoint(point)
	if circle.Visible ~= visible then circle.Visible = visible end
	if not visible then
		own.screen = nil
		return
	end
	local point2 = Vector2.new(projected.X,projected.Y)
	local middle2 = camera.ViewportSize * 0.5
	if (point2 - middle2).Magnitude < 0.75 then point2 = middle2 end
	local previous = own.screen
	if previous and dt < 0.12 then
		local delta = point2 - previous
		local errorSize = delta.Magnitude
		if errorSize < 0.32 then
			point2 = previous
		elseif errorSize < camera.ViewportSize.Y * 0.28 then
			local rate = 15 + math.min(100,errorSize * 2.7)
			local residual = math.min(math.exp(-dt * rate), 3.5 / errorSize)
			point2 = point2 - delta * residual
		end
	end
	own.screen = point2
	local pos = UDim2.fromOffset(point2.X,point2.Y)
	if circle.Position ~= pos then circle.Position = pos end
	local height = camera.ViewportSize.Y
	if height ~= own.height then
		own.height = height
		local thickness = math.clamp(height / 760,1.2,2)
		line.Thickness = thickness
	end
	local projectedSize = height * own.dispersion * range / (100 * math.max(1,projected.Z) * math.tan(math.rad(camera.FieldOfView * 0.5)))
	local minimum = math.clamp(height * 0.052,46,90)
	local base = math.max(minimum,projectedSize)
	local goal = math.min(base * (1 + currentBloom),height * 0.8,2900)
	local rate = goal > diameter and 24 or 16
	local size = diameter + (goal - diameter) * (1 - math.exp(-rate * dt))
	if math.abs(size - goal) < 0.15 then size = goal end
	if math.abs(size - diameter) > 0.04 then
		diameter = size
		circle.Size = UDim2.fromOffset(size,size)
	end
end

local function sound(parent, name)
	local template = assets:FindFirstChild(name)
	if not template or template.SoundId == "" then return nil end
	local clip = template:Clone()
	clip.Parent = parent
	if not clip.Looped then
		clip:Play()
		debris:AddItem(clip, 16)
	end
	return clip
end

local function mix(clip, volume, pitch, dt)
	if not clip then return end
	local target = volume * assets[clip.Name].Volume
	clip.Volume = clip.Volume + (target - clip.Volume) * (1 - math.exp(-dt * 8))
	clip.PlaybackSpeed = clip.PlaybackSpeed + (pitch - clip.PlaybackSpeed) * (1 - math.exp(-dt * 6))
	if clip.Volume > 0.005 then
		if not clip.IsPlaying then clip:Play() end
	elseif clip.IsPlaying then
		clip:Stop()
	end
end

local function emitter(parent, name)
	local particle = assets[name]:Clone()
	particle.Parent = parent
	return particle
end

local function anchor(position, direction)
	local part = Instance.new("Part")
	part.Name = "ChampionEffect"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	part.Transparency = 1
	local axis = math.abs(direction.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
	part.CFrame = CFrame.lookAt(position, position + direction, axis)
	part.Parent = workspace
	local socket = Instance.new("Attachment")
	socket.Parent = part
	debris:AddItem(part, 16)
	return socket
end

local function build(model)
	local root = model:FindFirstChild("RootPart")
	local hull = model:FindFirstChild("Hull")
	local turret = model:FindFirstChild("Turret")
	if not root or not hull or not turret then return end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {model}
	params.IgnoreWater = true
	params.RespectCanCollide = true
	local item = {
		root = root, turret = turret, exhaust = {}, dust = {}, params = params,
		engine = sound(root, "Engine"), treads = sound(root, "Tracks"),
		motor = sound(turret, "Traverse"), previous = root.CFrame:ToObjectSpace(turret.CFrame)
	}
	for i = 1, 2 do
		local outlet = hull:FindFirstChild("HP_Track_Exhaus_" .. i)
		if outlet then
			local gas = emitter(outlet, "Exhaust")
			gas.Size = NumberSequence.new(0.8, 4.9)
			gas.Lifetime = NumberRange.new(1.35, 2.55)
			gas.Color = ColorSequence.new(Color3.fromRGB(48,49,51), Color3.fromRGB(123,122,116))
			gas.Transparency = NumberSequence.new(0.53, 1)
			gas.Speed = NumberRange.new(4,10)
			gas.VelocityInheritance = 0.32
			table.insert(item.exhaust,gas)
		end
		local socket = Instance.new("Attachment")
		socket.Name = "TrackDust"
		socket.Position = Vector3.new(i == 1 and -5.54 or 5.54, -2.7, 9)
		socket.Parent = root
		table.insert(item.dust, emitter(socket, "Dust"))
	end
	return item
end

local function updateVehicle(item, dt, distance)
	local root = item.root
	local cf = root.CFrame
	local motion = root.AssemblyLinearVelocity:Dot(cf.LookVector)
	local turn = root.AssemblyAngularVelocity:Dot(cf.UpVector)
	local relative = cf:ToObjectSpace(item.turret.CFrame)
	local _, angle = item.previous:ToObjectSpace(relative):ToAxisAngle()
	item.previous = relative
	local moving = math.clamp((math.abs(motion) - 0.18) / 40 + math.abs(turn) * 0.65, 0, 1)
	local rpm = math.min(1, moving * 1.15 + (own and own.root == root and math.abs(input.getThrottle()) * 0.25 or 0))
	local audible = distance < 550 and 1 or 0
	mix(item.engine, (0.46 + 0.54 * rpm) * audible, 0.73 + rpm * 0.65, dt)
	mix(item.treads, math.sqrt(moving) * audible, 0.69 + moving * 0.65, dt)
	mix(item.motor, math.min(1, angle / dt * 2.4) * audible, 0.92 + math.min(0.22, angle / dt), dt)
	for _, particle in ipairs(item.exhaust) do
		particle.Enabled = distance < 240
		particle.Rate = (5 + rpm * 16) * (distance > 120 and 0.42 or 1)
	end
	for _, particle in ipairs(item.dust) do
		local socket = particle.Parent
		local x = socket.Position.X
		local speed = motion + turn * x
		local active = false
		if distance < 210 and math.abs(speed) > 1 then
			local z = speed > 0 and 9 or -9
			local hit = workspace:Raycast(cf:PointToWorldSpace(Vector3.new(x, 0, z)), -cf.UpVector * 4.2, item.params)
			if hit and not metal[hit.Material] and hit.Material ~= Enum.Material.Ice then
				socket.Position = cf:PointToObjectSpace(hit.Position) + Vector3.yAxis * 0.25
				local soft = hit.Material == Enum.Material.Sand or hit.Material == Enum.Material.Ground or hit.Material == Enum.Material.Mud
				particle.Rate = math.min(1, math.abs(speed) / 26) * (soft and 25 or 9)
				active = true
			end
		end
		particle.Enabled = active
	end
end

local function smoke(model)
	local gun = model and model:FindFirstChild("Gun")
	local muzzle = gun and gun:FindFirstChild("HP_gunFire")
	if not muzzle then return end
	local puff = emitter(muzzle, "Smoke")
	puff.LockedToPart = false
	puff.VelocityInheritance = 0.1
	puff.Size = NumberSequence.new(0.55, 3.9)
	puff.Transparency = NumberSequence.new(0.53, 1)
	puff.Lifetime = NumberRange.new(0.85, 1.65)
	puff.Speed = NumberRange.new(1.3, 3.3)
	puff.Acceleration = Vector3.new(0, 3.6, 0)
	puff.Drag = 1.15
	puff.SpreadAngle = Vector2.new(14, 14)
	puff.Color = ColorSequence.new(Color3.fromRGB(86,83,79), Color3.fromRGB(155,150,141))
	puff.Rate = 17
	puff.Enabled = true
	task.delay(0.8, function() if puff.Parent then puff.Rate = 8 end end)
	task.delay(2.85, function() if puff.Parent then puff.Enabled = false end end)
	debris:AddItem(puff, 5)
end

local function beam(part)
	local head = part:FindFirstChildOfClass("Attachment")
	local tail = Instance.new("Attachment")
	tail.Parent = part
	local line = Instance.new("Beam")
	line.Attachment0 = head
	line.Attachment1 = tail
	line.FaceCamera = true
	line.LightEmission = 1
	line.LightInfluence = 0
	line.Color = ColorSequence.new(Color3.fromRGB(255,244,197), Color3.fromRGB(255,152,66))
	line.Transparency = NumberSequence.new(0.04, 1)
	line.Width1 = 0.025
	line.Segments = 4
	line.Parent = part
	part.Shape = Enum.PartType.Ball
	return tail, line
end

local function update(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local now = workspace:GetServerTimeNow()
	for id, tracer in pairs(tracers) do
		local t = math.max(0, now - tracer.start)
		if t > tracer.life then
			tracer.part:Destroy()
			tracers[id] = nil
		else
			local head = tracer.origin + (tracer.velocity + tracer.gravity * (0.5 * t)) * t
			local past = math.max(0, t - 0.036)
			local back = tracer.origin + (tracer.velocity + tracer.gravity * (0.5 * past)) * past
			local size = math.clamp((camera.CFrame.Position - head).Magnitude * 0.0026, 0.43, 2.75)
			local part = tracer.part
			part.Size = Vector3.one * size
			part.CFrame = CFrame.new(head)
			tracer.tail.Position = back - head
			tracer.line.Width0 = size * 0.76
			part.Transparency = 0
		end
	end
	elapsed = elapsed + dt
	if elapsed < 0.08 then return end
	for model, item in pairs(tracks) do
		if not item then
			item = build(model)
			tracks[model] = item or false
		end
		if item and item.root.Parent and item.turret.Parent then
			local distance = (item.root.Position - camera.CFrame.Position).Magnitude
			if distance < 550 or not item.sleeping then
				updateVehicle(item, elapsed, distance)
				if distance >= 550 then
					for _, key in ipairs({"engine", "treads", "motor"}) do
						local clip = item[key]
						if clip then
							clip:Stop()
							clip.Volume = 0
						end
					end
				end
				item.sleeping = distance >= 550
			end
		end
	end
	elapsed = 0
end

local function shot(id, model, origin, velocity, gravity, stamp, recoil, life, ready, ammo)
	local direction = velocity.Unit
	if own and own.model == model then
		local root = own.root
		if not root.Anchored then
			root:ApplyImpulseAtPosition(-direction * root.AssemblyMass * recoil, own.turret.Position)
		end
		cameraController.kick()
		nextReady = ready
		if stamp >= (own.stamp or 0) then
			own.stamp = stamp
			targetBloom = (model:GetAttribute("CoolantEnd") or 0) > stamp and 1.5 or 3
			currentBloom = targetBloom
		end
		local current = own
		if ammo > 0 then
			local remaining = ready - workspace:GetServerTimeNow()
			task.delay(math.max(0, remaining - 2.77725), function()
				if own == current then sound(root, "Reload") end
			end)
			task.delay(math.max(0, remaining), function()
				if own == current then sound(root, "Ready") end
			end)
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local distance = (camera.CFrame.Position - origin).Magnitude
	if distance < 1800 then
		local socket = anchor(origin, direction)
		sound(socket, "Shot")
		if distance < 850 then
			emitter(socket, "Flash"):Emit(5)
			local blast = emitter(socket,"Smoke")
			blast.Color = ColorSequence.new(Color3.fromRGB(94,87,81),Color3.fromRGB(170,163,153))
			blast.Size = NumberSequence.new(1.7, 9.5)
			blast.SpreadAngle = Vector2.new(48,48)
			blast.Transparency = NumberSequence.new(0.57,1)
			blast:Emit(distance < 250 and 22 or 8)
			if distance < 420 then smoke(model) end
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 190, 96)
			light.Brightness = 6
			light.Range = 26
			light.Parent = socket
			debris:AddItem(light, 0.075)
		end
	end
	local part = anchor(origin, direction).Parent
	part.Color = Color3.fromRGB(255, 238, 181)
	part.Material = Enum.Material.Neon
	local tail, line = beam(part)
	tracers[id] = {tail = tail, line = line, part = part, origin = origin, velocity = velocity, gravity = gravity, start = workspace:GetServerTimeNow(), life = life}
end

local function impact(id, position, normal, material)
	local tracer = tracers[id]
	if tracer then
		tracers[id] = nil
		local delta = position - tracer.origin
		local length = delta.Magnitude
		if length > 2 then
			local part = tracer.part
			part.CFrame = CFrame.new(position)
			part.Transparency = 1
			tracer.tail.Position = -delta.Unit * math.min(length, 128)
			tracer.line.Width0 = math.clamp(length * 0.0014, 0.32, 1.65)
			tweens:Create(tracer.tail, TweenInfo.new(0.055), {Position = Vector3.zero}):Play()
			debris:AddItem(part, 0.07)
		else
			tracer.part:Destroy()
		end
	end
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 1000 then return end
	local socket = anchor(position, normal)
	sound(socket, metal[material] and "HitMetal" or "HitGround")
	local dust = emitter(socket,"Impact")
	local close = (camera.CFrame.Position - position).Magnitude < 420
	dust.Speed = NumberRange.new(12, 39)
	dust.Size = NumberSequence.new(1.4, 10.5)
	dust:Emit(metal[material] and 8 or (close and 32 or 16))
	local flash = emitter(socket,"Flash")
	flash.Size = NumberSequence.new(3, 5)
	flash:Emit(2)
	if metal[material] or material == Enum.Material.Rock or material == Enum.Material.Concrete then
		emitter(socket, "Sparks"):Emit(16)
	end
end

function controller.detach()
	own = nil
	if gui then gui:Destroy() end
	gui = nil
	circle = nil
	line, dot = nil, nil
end

function controller.attach(rig, config)
	controller.detach()
	if not config.firepower.apfsds then return end
	own = {rig = rig, dispersion = config.firepower.dispersion, root = rig.root, turret = rig.turret, model = rig.model, reload = config.firepower.reloadTime}
	gui = Instance.new("ScreenGui")
	gui.Name = "ChampionSight"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 8
	local marker = crosshair:Clone()
	createCircle(marker)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function controller.start(vehicles, controls)
	input = controls
	local function track(model)
		if model:IsA("Model") and model:GetAttribute("VehicleId") == "GB140_Champion" and tracks[model] == nil then
			tracks[model] = false
		end
	end
	vehicles.ChildAdded:Connect(track)
	vehicles.ChildRemoved:Connect(function(model)
		tracks[model] = nil
	end)
	for _, model in ipairs(vehicles:GetChildren()) do track(model) end
	run.Heartbeat:Connect(update)
	run:BindToRenderStep("ChampionSight", Enum.RenderPriority.Camera.Value + 3, aim)
	input.onFire(function()
		if not own or not fireEvent then return end
		local now = workspace:GetServerTimeNow()
		if now - lastRequest < 0.16 or now < (own.model:GetAttribute("ReloadEnd") or 0) then return end
		lastRequest = now
		fireEvent:FireServer(own.model)
	end)
	task.spawn(function()
		net.remoteEvent(net.names.shotEffect).OnClientEvent:Connect(function(kind, ...)
			if kind == "shot" then shot(...) elseif kind == "impact" then impact(...) end
		end)
		fireEvent = net.remoteEvent(net.names.fire)
		net.unreliableEvent("ChampionDispersion").OnClientEvent:Connect(function(model, value, stamp)
			if own and own.model == model and stamp >= (own.stamp or 0) then
				own.stamp = stamp
				targetBloom = math.clamp(value / 80, 0, 3)
			end
		end)
		local coolant = net.remoteEvent("ChampionCoolant")
		game:GetService("UserInputService").InputBegan:Connect(function(event, processed)
			if not processed and own and not input.blocked() and event.KeyCode == Enum.KeyCode.X then
				coolant:FireServer(own.model)
			end
		end)
	end)
end

return controller