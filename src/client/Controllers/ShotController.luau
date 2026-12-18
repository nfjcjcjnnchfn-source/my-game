local run = game:GetService("RunService")
local debris = game:GetService("Debris")
local tweens = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local net = require(shared:WaitForChild("Net"))
local assets = shared:WaitForChild("ChampionAssets")
local cameraControl = require(script.Parent:WaitForChild("CameraController"))
local glowTemplate = assets:WaitForChild("TracerGlow")
local muzzleEffects = setmetatable({},{__mode = "k"})
local crosshair = assets:WaitForChild("Crosshair")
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
local circle, layers, dot, targetBloom, currentBloom, nextReady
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

local started, previousProgress
local split = ColorSequence.new({
	ColorSequenceKeypoint.new(0,green),
	ColorSequenceKeypoint.new(0.498,green),
	ColorSequenceKeypoint.new(0.502,red),
	ColorSequenceKeypoint.new(1,red)
})
local function makeArc(ring, right)
	local clip = Instance.new("Frame")
	clip.Name = right and "RightArc" or "LeftArc"
	clip.BackgroundTransparency = 1
	clip.BorderSizePixel = 0
	clip.ClipsDescendants = true
	clip.Position = UDim2.new(right and 0.5 or 0,right and 0 or -5,0,-5)
	clip.Size = UDim2.new(0.5,5,1,10)
	clip.ZIndex = 2
	clip.Visible = false
	local face = Instance.new("Frame")
	face.Name = "Arc"
	face.BackgroundTransparency = 1
	face.BorderSizePixel = 0
	face.Position = UDim2.fromOffset(right and 0 or 5,5)
	face.AnchorPoint = Vector2.new(right and 0.5 or 0,0)
	face.Size = UDim2.new(2,-10,1,-10)
	face.ZIndex = 2
	round(face)
	local edge = stroke(face,Color3.new(1,1,1),0.07)
	local gradient = Instance.new("UIGradient")
	gradient.Color = split
	gradient.Parent = edge
	face.Parent = clip
	clip.Parent = ring
	return {frame = clip, edge = edge, gradient = gradient}
end

local function progressAt(now, startTime, finish, empty)
	if empty then return 0 end
	if now >= finish then return 1 end
	return math.clamp((now - startTime) / math.max(0.001,finish - startTime),0,1)
end

local function updateReload(now)
	local finish = math.max(nextReady,own.model:GetAttribute("ReloadEnd") or 0)
	local startTime = finish == nextReady and started or finish - own.reload
	local progress = progressAt(now,startTime,finish,(own.model:GetAttribute("Ammo") or 1) <= 0)
	if previousProgress == progress then return end
	local active = progress > 0 and progress < 1
	for _, layer in ipairs(layers) do
		if active ~= layer.active then
			layer.active = active
			layer.line.Enabled = not active
			layer.right.frame.Visible = active
			layer.left.frame.Visible = active
		end
		if active then
			layer.right.gradient.Rotation = math.min(180,progress * 360)
			layer.left.gradient.Rotation = math.max(180,progress * 360)
		else
			layer.line.Color = progress == 1 and green or red
		end
	end
	previousProgress = progress
end

local function newLayer(parent)
	local face = Instance.new("Frame")
	face.Name = "Rim"
	face.BackgroundTransparency = 1
	face.BorderSizePixel = 0
	face.AnchorPoint = center
	face.Position = middle
	face.Visible = false
	round(face)
	face.Parent = parent
	return {frame = face, line = stroke(face,green,0.07), right = makeArc(face,true), left = makeArc(face,false)}
end

local function drawLayer(layer,size,weight)
	if weight < 0.0001 then
		if layer.frame.Visible then layer.frame.Visible = false end
		return
	end
	if layer.size ~= size then
		layer.size = size
		layer.frame.Size = UDim2.fromOffset(size,size)
	end
	local alpha = 1 - 0.93 * weight * (1 + 0.22 * (1 - weight))
	if layer.alpha ~= alpha then
		layer.alpha = alpha
		layer.line.Transparency = alpha
		layer.left.edge.Transparency = alpha
		layer.right.edge.Transparency = alpha
	end
	if not layer.frame.Visible then layer.frame.Visible = true end
end

local function draw(size)
	if size == own.drawSize then return end
	own.drawSize = size
	local radius = size * 0.5
	local low = math.floor(radius)
	local mix = radius - low
	local index = 1 + low % 2
	drawLayer(layers[index],low * 2,1 - mix)
	drawLayer(layers[3 - index],low * 2 + 2,mix)
end

local function createCircle(marker)
	local ring = Instance.new("Frame")
	ring.Name = "DispersionCircle"
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	ring.AnchorPoint = center
	ring.Position = middle
	ring.Size = UDim2.fromOffset(2,2)
	ring.ZIndex = 1
	layers = {newLayer(ring),newLayer(ring)}
	started, previousProgress = 0,nil
	marker.Size = UDim2.fromOffset(24,24)
	marker.ScaleType = Enum.ScaleType.Fit
	marker.AnchorPoint = center
	marker.Position = middle
	marker.ZIndex = 6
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
	dot.Size = UDim2.fromOffset(18,18)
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
			local size = math.clamp(math.round(source.Size.X.Offset * 1.25), 16, 32)
			image.Size = UDim2.fromOffset(size,size)
		end
		local ok, err = pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({image})
		end)
		if dot == image and (not ok or not image.IsLoaded) then
			warn("Champion V6: CenterDot failed to load",source.Image,err or "Check image ID and permissions")
		end
	end)
	circle, targetBloom, currentBloom, nextReady = ring, 0, 0, 0
end

local function advance(value, goal, dt, aimTime)
	if dt <= 0 or value == goal then return value end
	if value < goal then return goal + (value - goal) * math.exp(-8 * dt) end
	local tail = 0.13
	local logRatio = math.log((1 + value) / (1 + goal))
	local remaining = logRatio < tail and 2 * math.sqrt(tail * logRatio) or logRatio + tail
	remaining = remaining - dt / math.max(0.1,aimTime)
	if remaining <= 0 then return goal end
	local exponent = remaining < 2 * tail and remaining * remaining / (4 * tail) or remaining - tail
	return math.max(goal,(1 + goal) * math.exp(exponent) - 1)
end

local function startRecoil()
	local camera = workspace.CurrentCamera
	local scoped = cameraControl.isScoped()
	local centerPoint = camera and camera.ViewportSize * 0.5
	local point = centerPoint and scoped and own.scoped and own.screen or centerPoint
	own.recoil = {
		started = os.clock(),
		offset = point and point - centerPoint or Vector2.zero,
		height = camera and math.max(1,camera.ViewportSize.Y) or 1,
		look = camera and camera.CFrame.LookVector,
		revision = cameraControl.revision(),
		inScope = scoped
	}
end

local function recoilAnchor(camera)
	local lock = own.recoil
	if not lock then return nil,1 end
	local age = os.clock() - lock.started
	if age >= 0.8 then
		own.recoil = nil
		return nil,1
	end
	if not own.scoped then return nil,1 end
	local viewport = camera.ViewportSize
	if not lock.inScope then
		lock.inScope = true
		lock.look = camera.CFrame.LookVector
		lock.revision = cameraControl.revision()
		lock.offset = Vector2.zero
	end
	local zoomScale = math.tan(math.rad(camera.FieldOfView * 0.5))
	if lock.look and not lock.release and lock.revision ~= cameraControl.revision() then
		local motion = (camera.CFrame.LookVector - lock.look).Magnitude
		if motion * viewport.Y > 7 * zoomScale then
			lock.release = age
		end
	end
	local t = (age - 0.46) / 0.34
	if lock.release then t = math.max(t,(age - lock.release) / 0.085) end
	if t >= 1 then
		own.recoil = nil
		return nil,1
	end
	t = math.max(0,t)
	local point = viewport * 0.5 + lock.offset * (viewport.Y / lock.height)
	return point,t * t * t * (10 + t * (-15 + t * 6))
end

local function beginBloom(stamp,peak,now)
	if not stamp or stamp <= (own.shotStamp or 0) then return end
	own.shotStamp = stamp
	own.holdUntil = stamp + 0.16
	if now - stamp > 0.55 then return end
	own.speed = 0
	own.attack = now
	own.from = currentBloom
	own.peak = math.max(currentBloom,peak)
	if stamp >= (own.stamp or 0) then
		own.stamp = stamp
		own.bloomGoal = 0
		targetBloom = peak
	end
end

local function animate(now,dt)
	if own.attack then
		local t = math.clamp((now - own.attack) / 0.145,0,1)
		currentBloom = own.from + (own.peak - own.from) * (t * t * (3 - 2 * t))
		if t < 1 then return end
		own.attack = nil
		return
	end
	local age = math.max(0,now - math.max(own.stamp or now,own.holdUntil or 0))
	local goal = own.bloomGoal or 0
	local predicted = advance(targetBloom,goal,age,own.aimTime)
	local rate = predicted > currentBloom and 43 or 36
	local delta = currentBloom - predicted
	local velocity = own.speed or 0
	local step = math.min(dt,0.06)
	local decay = math.exp(-rate * step)
	local term = (velocity + rate * delta) * step
	own.speed = (velocity - rate * term) * decay
	currentBloom = math.clamp(predicted + (delta + term) * decay,0,3)
	if math.abs(currentBloom - predicted) < 0.000001 and math.abs(own.speed) < 0.00001 then
		currentBloom,own.speed = predicted,0
	end
end

local function scopeEffects()
	local scope = cameraControl.isScoped()
	if scope == own.scoped then return end
	own.scoped = scope
	own.screen = nil
	own.pixelX,own.pixelY = nil,nil
	if not scope and own.recoil then own.recoil.inScope = false end
	if not scope then return end
	local item = tracks[own.model]
	if item then
		for _,list in ipairs({item.dust,item.exhaust}) do
			for _,particle in ipairs(list) do
				particle.Enabled = false
				particle:Clear()
			end
		end
	end
	for effect in pairs(muzzleEffects) do
		if effect.Parent then
			effect.Enabled = false
			if effect:IsA("ParticleEmitter") then effect:Clear() end
		end
	end
end

local function predict(joint,muzzle,state,now)
	local start = muzzle.Position
	local direction = muzzle.LookVector
	local old = own.lastMuzzle
	if old and now < own.refresh and (start - old.Position).Magnitude < 0.002
		and (direction - old.LookVector).Magnitude < 0.000008 then
		return own.impactPoint,own.impactRange
	end
	local params = own.sightParams
	local obstruction = workspace:Raycast(joint.Position,start - joint.Position,params)
	local point = obstruction and obstruction.Position or start
	local range = 0
	if not obstruction then
		local speed = state.speed
		local step = math.max(1,speed / 30)
		local fall = Vector3.yAxis * (0.5 * workspace.Gravity / (speed * speed))
		while range < state.maxRange do
			local distance = math.min(range + step,state.maxRange)
			local goal = start + direction * distance - fall * (distance * distance)
			local hit = workspace:Raycast(point,goal - point,params)
			if hit then
				range = range + (hit.Position - point).Magnitude
				point = hit.Position
				break
			end
			point,range = goal,distance
		end
	end
	own.refresh,own.lastMuzzle = now + 0.04,muzzle
	own.impactPoint,own.impactRange = point,range
	return point,range
end

local function aim(dt)
	if not gui or not circle or not own then return end
	scopeEffects()
	local enabled = not input.blocked()
	if gui.Enabled ~= enabled then gui.Enabled = enabled end
	local camera = workspace.CurrentCamera
	local state = turret.getState()
	if not enabled or not camera or not state then return end
	local now = workspace:GetServerTimeNow()
	updateReload(now)
	animate(now,dt)
	local anchorPoint,blend = recoilAnchor(camera)
	local rig = own.rig
	local joint = rig.hull.CFrame * rig.turretMotor.C0 * CFrame.Angles(0,state.yaw,0)
		* state.turretToGunJoint * CFrame.Angles(state.pitch,0,0)
	local muzzle = joint * state.muzzleOffset
	local middle2 = camera.ViewportSize * 0.5
	local point2 = anchorPoint
	local projectedSize = own.base or 0
	if blend > 0 then
		local point,range = predict(joint,muzzle,state,now)
		local projected,visible = camera:WorldToViewportPoint(point)
		if visible then
			local offset = Vector2.new(projected.X,projected.Y) - middle2
			local live = middle2 + offset * math.min(1,offset.Magnitude / 1.5)
			point2 = anchorPoint and anchorPoint:Lerp(live,blend) or live
			local focal = camera.ViewportSize.Y / math.tan(math.rad(camera.FieldOfView * 0.5))
			projectedSize = focal * own.dispersion * range / (100 * math.max(1,projected.Z))
		elseif not anchorPoint then
			circle.Visible = false
			own.screen = nil
			return
		end
	end
	if not circle.Visible then circle.Visible = true end
	local previous = own.screen
	if previous and blend > 0 and dt < 0.12 then
		local delta = point2 - previous
		local errorSize = delta.Magnitude
		if errorSize > 0 and errorSize < camera.ViewportSize.Y * 0.28 then
			local rate = 15 + math.min(100,errorSize * 2.7)
			local residual = math.min(math.exp(-dt * rate), 3.5 / errorSize)
			point2 = point2 - delta * residual
		end
	end
	own.screen = point2
	local x,y = own.pixelX,own.pixelY
	if not previous or math.abs(point2.X - x) > 0.62 then x = math.round(point2.X) end
	if not previous or math.abs(point2.Y - y) > 0.62 then y = math.round(point2.Y) end
	own.pixelX,own.pixelY = x,y
	local pos = UDim2.fromOffset(x,y)
	if circle.Position ~= pos then circle.Position = pos end
	local height = camera.ViewportSize.Y
	if height ~= own.height then
		own.height = height
		local thickness = math.clamp(height / 760,1.2,2)
		for _,layer in ipairs(layers) do
			layer.line.Thickness = thickness
			layer.right.edge.Thickness = thickness
			layer.left.edge.Thickness = thickness
		end
	end
	local minimum = math.clamp(height * 0.052,46,90)
	local base = math.max(minimum,projectedSize)
	local previousBase = own.base or base
	own.base = base + (previousBase - base) * math.exp(-20 * dt)
	if math.abs(own.base - base) < 0.0001 then own.base = base end
	draw(math.min(own.base * (1 + currentBloom),height * 0.8,2900))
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

local function audioSocket(root,name,position)
	local socket = Instance.new("Attachment")
	socket.Name = name
	socket.Position = position
	socket.Parent = root
	return socket
end

local exhaustProfiles = {}
for i = 0,20 do
	local load = i / 20
	local opacity = 0.24 + 0.24 * load
	local life = 0.92 / (1 + 1.36 * load)
	exhaustProfiles[i] = {
		rate = 5 + load * 20,
		life = NumberRange.new(life * 0.66,life),
		speed = NumberRange.new(1.8 + load * 1.8,4.2 + load * 3.2),
		size = NumberSequence.new(0.74 + load * 0.23,3.8 + load * 1.2),
		fade = NumberSequence.new({
			NumberSequenceKeypoint.new(0,1 - opacity * 0.68),
			NumberSequenceKeypoint.new(0.15,1 - opacity),
			NumberSequenceKeypoint.new(0.52,1 - opacity * 0.43),
			NumberSequenceKeypoint.new(0.82,1 - opacity * 0.08),
			NumberSequenceKeypoint.new(1,1)
		})
	}
end

local function updateExhaust(item,dt,speed,turn,throttle,distance,suppress)
	local motion = math.clamp((speed - 0.35) / 40.8,0,1)
	local load = math.clamp(math.sqrt(motion) * 0.88 + math.min(0.32,math.abs(turn) * 0.54)
		+ throttle * (0.32 - motion * 0.2),0,1)
	local previous = item.load or load
	local rate = load > previous and 8 or 4
	item.load = previous + (load - previous) * (1 - math.exp(-dt * rate))
	local index = math.floor(math.max(motion,item.load) * 20 + 0.5)
	local profile = exhaustProfiles[index]
	local density = math.clamp((240 - distance) / 120,0,1)
	local visible = not suppress and density > 0
	for _,gas in ipairs(item.exhaust) do
		if visible then
			if item.profile ~= profile then
				gas.Lifetime = profile.life
				gas.Transparency = profile.fade
				gas.Speed = profile.speed
				gas.Size = profile.size
			end
			local count = math.floor(profile.rate * density + 0.5)
			if gas.Rate ~= count then gas.Rate = count end
		end
		if gas.Enabled ~= visible then gas.Enabled = visible end
	end
	if visible then item.profile = profile end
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
	local rear = audioSocket(root,"EngineAudio",Vector3.new(0,0,7.5))
	local left = audioSocket(root,"LeftTrackAudio",Vector3.new(-5.54,-1.7,0))
	local right = audioSocket(root,"RightTrackAudio",Vector3.new(5.54,-1.7,0))
	local item = {
		sockets = {rear,left,right}, root = root, turret = turret, exhaust = {}, dust = {}, params = params,
		engine = sound(rear, "Engine"), treads = sound(left, "Tracks"), rightTreads = sound(right,"Tracks"),
		motor = sound(turret, "Traverse"), previous = root.CFrame:ToObjectSpace(turret.CFrame)
	}
	for i = 1, 2 do
		local outlet = hull:FindFirstChild("HP_Track_Exhaus_" .. i)
		if outlet then
			local gas = emitter(outlet, "Exhaust")
			gas.Enabled = false
			gas.LockedToPart = false
			gas.Color = ColorSequence.new(Color3.fromRGB(150,153,155), Color3.fromRGB(217,215,208))
			gas.LightInfluence = 0.52
			gas.Acceleration = Vector3.new(0,3.8,0)
			gas.Drag = 1.6
			gas.VelocityInheritance = 0.48
			table.insert(item.exhaust,gas)
		end
		local socket = Instance.new("Attachment")
		socket.Name = "TrackDust"
		socket.Position = Vector3.new(i == 1 and -5.54 or 5.54, -2.7, 9)
		socket.Parent = root
		table.insert(item.sockets,socket)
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
	local leftSpeed = math.clamp(math.abs(motion - turn * 5.54) / 40,0,1)
	local rightSpeed = math.clamp(math.abs(motion + turn * 5.54) / 40,0,1)
	mix(item.treads, math.sqrt(leftSpeed) * audible * 0.62, 0.69 + leftSpeed * 0.65, dt)
	mix(item.rightTreads, math.sqrt(rightSpeed) * audible * 0.62, 0.694 + rightSpeed * 0.65, dt)
	mix(item.motor, math.min(1, angle / dt * 2.4) * audible, 0.92 + math.min(0.22, angle / dt), dt)
	local suppress = own and own.root == root and cameraControl.isScoped()
	local throttle = own and own.root == root and math.abs(input.getThrottle()) or 0
	local velocity = root.AssemblyLinearVelocity
	local groundSpeed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	updateExhaust(item,dt,groundSpeed,turn,throttle,distance,suppress)
	for _, particle in ipairs(item.dust) do
		local socket = particle.Parent
		local x = socket.Position.X
		local speed = motion + turn * x
		local active = false
		if not suppress and distance < 210 and math.abs(speed) > 1 then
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
	if own and own.model == model then muzzleEffects[puff] = true end
	puff.LockedToPart = false
	puff.VelocityInheritance = 0.1
	puff.Size = NumberSequence.new(0.55, 3.9)
	puff.Transparency = NumberSequence.new(0.39, 1)
	puff.LightInfluence = 0.45
	puff.Lifetime = NumberRange.new(0.85, 1.65)
	puff.Speed = NumberRange.new(1.3, 3.3)
	puff.Acceleration = Vector3.new(0, 3.6, 0)
	puff.Drag = 1.15
	puff.SpreadAngle = Vector2.new(14, 14)
	puff.Color = ColorSequence.new(Color3.fromRGB(188,187,182), Color3.fromRGB(232,230,224))
	puff.Rate = 27
	puff.Enabled = true
	task.delay(0.8, function() if puff.Parent then puff.Rate = 13 end end)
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
	part.Shape = Enum.PartType.Block
	return tail, line
end

local function makeGlow(part)
	if glowTemplate.Image == "" then return end
	local display = Instance.new("BillboardGui")
	display.Name = "Tracer"
	display.Adornee = part
	display.AlwaysOnTop = false
	display.LightInfluence = 0
	display.Size = UDim2.fromOffset(14,28)
	local image = glowTemplate:Clone()
	image.AnchorPoint = center
	image.Position = middle
	image.Size = UDim2.fromScale(1,1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Visible = true
	image.Parent = display
	display.Parent = part
	return display,image
end

local function pathPoint(tracer,t)
	local point = tracer.origin + (tracer.velocity + tracer.gravity * (0.5 * t)) * t
	local ray = tracer.launch
	if not ray or not cameraControl.isScoped() then return point end
	local interval = math.min(0.085,tracer.hitTime or tracer.life)
	if t >= interval or interval <= 0 then return point end
	local along = (point - ray.Origin):Dot(ray.Direction)
	if along < 1 then return point end
	local u = t / interval
	return (ray.Origin + ray.Direction * along):Lerp(point,u * u * (3 - 2 * u))
end

local function visualTime(tracer,age)
	if not tracer.launch then return age + tracer.delay * (1 - math.exp(-age * 12)) end
	if tracer.hitTime then
		local fraction = math.clamp((age - tracer.hitAge) / tracer.finishDuration,0,1)
		return tracer.hitFrom + (tracer.hitTime - tracer.hitFrom) * fraction
	end
	return age * age / (age + 0.035)
end

local function renderShots()
	if not next(tracers) then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local now = workspace:GetServerTimeNow()
	local height = math.max(1,camera.ViewportSize.Y)
	local focal = height / (2 * math.tan(math.rad(camera.FieldOfView * 0.5)))
	for id,tracer in pairs(tracers) do
		local age = math.max(0,now - tracer.received)
		local t = visualTime(tracer,age)
		local part = tracer.part
		if t > tracer.life or not part.Parent then
			part:Destroy()
			tracers[id] = nil
		else
			local head = pathPoint(tracer,t)
			local past = math.max(0,t - 0.014)
			local back = pathPoint(tracer,past)
			local direction = (tracer.velocity + tracer.gravity * t).Unit
			local frame = CFrame.lookAt(head,head + direction)
			local distance = (camera.CFrame.Position - head).Magnitude
			local mine = own and own.model == tracer.model
			local scoped = mine and cameraControl.isScoped()
			local pixels = math.clamp(height / 900,0.85,1.8) * (scoped and 4.9 or (mine and 2.85 or 1.65))
			local width = math.clamp(distance * pixels / focal,scoped and 0.026 or 0.065,scoped and 5.2 or 3.4)
			local length = math.min(width * 3.65,7.5)
			part.Size = Vector3.new(width,width,length)
			part.CFrame = frame
			part.Transparency = distance < 3 and 1 or 0
			tracer.tail.Position = frame:VectorToObjectSpace(back - head)
			tracer.line.Width0 = width * (scoped and 1.10 or 0.96)
			if tracer.display then
				local scale = math.clamp(height / 900,0.75,1.8)
				local size = math.round(scale * (scoped and 40 or (mine and 28 or 17)) / (1 + distance / (scoped and 8500 or 4300)))
				if size ~= tracer.size then
					tracer.size = size
					tracer.display.Size = UDim2.fromOffset(size,2 * size)
				end
				local localDir = camera.CFrame:VectorToObjectSpace(direction)
				local lateral = math.sqrt(localDir.X * localDir.X + localDir.Y * localDir.Y)
				if lateral > 0.015 and not scoped then
					tracer.image.Rotation = math.deg(math.atan2(localDir.X,localDir.Y))
				end
				tracer.display.Enabled = distance > 3
			end
		end
	end
end

local function update(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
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
					for _, key in ipairs({"engine", "treads", "rightTreads", "motor"}) do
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

local function shot(id, model, origin, velocity, gravity, stamp, recoil, life, ready, ammo, peak)
	local direction = velocity.Unit
	if own and own.model == model then
		if own.lastImpulse and stamp <= own.lastImpulse then return end
		own.lastImpulse = stamp
		startRecoil()
		local root = own.root
		if not root.Anchored then
			root:ApplyImpulseAtPosition(-direction * root.AssemblyMass * recoil, own.turret.Position)
		end
		nextReady, started = ready, stamp
		beginBloom(stamp,peak or 3,workspace:GetServerTimeNow())
		local current = own
		if ammo > 0 then
			local remaining = ready - workspace:GetServerTimeNow()
			task.delay(math.max(0, remaining - 2.77725), function()
				if own == current then sound(current.turret, "Reload") end
			end)
			task.delay(math.max(0, remaining), function()
				if own == current then sound(current.turret, "Ready") end
			end)
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local distance = (camera.CFrame.Position - origin).Magnitude
	if distance < 1800 then
		local socket = anchor(origin, direction)
		sound(socket, "Shot")
		local mine = own and own.model == model
		if distance < 850 and not (mine and cameraControl.isScoped()) then
			local flash = emitter(socket,"Flash")
			flash:Emit(5)
			local blast = emitter(socket,"Smoke")
			blast.Color = ColorSequence.new(Color3.fromRGB(175,172,166),Color3.fromRGB(227,224,216))
			blast.Size = NumberSequence.new(1.7, 9.5)
			blast.SpreadAngle = Vector2.new(48,48)
			blast.Transparency = NumberSequence.new(0.46,1)
			blast.LightInfluence = 0.5
			blast:Emit(distance < 250 and 30 or 10)
			if distance < 420 then smoke(model) end
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 190, 96)
			light.Brightness = 6
			light.Range = 26
			if mine then
				muzzleEffects[flash],muzzleEffects[blast],muzzleEffects[light] = true,true,true
			end
			light.Parent = socket
			debris:AddItem(light, 0.075)
		end
	end
	local part = anchor(origin, direction).Parent
	part.Color = Color3.fromRGB(255, 238, 181)
	part.Material = Enum.Material.Neon
	local tail, line = beam(part)
	local display,image = makeGlow(part)
	local received = workspace:GetServerTimeNow()
	local launch
	if own and own.model == model and cameraControl.isScoped() then
		local screen = own.screen or camera.ViewportSize * 0.5
		launch = camera:ViewportPointToRay(screen.X,screen.Y)
	end
	tracers[id] = {
		tail = tail, line = line, part = part, origin = origin, velocity = velocity, gravity = gravity,
		received = received, delay = math.clamp(received - stamp,0,0.12), life = life,
		model = model, display = display, image = image, launch = launch
	}
end

local function finishImpact(id, position, normal, material, model)
	local tracer = tracers[id]
	if tracer then
		tracers[id] = nil
		local delta = position - tracer.origin
		local length = delta.Magnitude
		if length > 2 then
			local part = tracer.part
			if tracer.display then tracer.display.Enabled = false end
			part.CFrame = CFrame.new(position)
			part.Transparency = 1
			tracer.tail.Position = -delta.Unit * math.min(length, tracer.launch and 12 or 42)
			tracer.line.Width0 = math.clamp(length * 0.0014, 0.32, 1.65)
			tweens:Create(tracer.tail, TweenInfo.new(0.055), {Position = Vector3.zero}):Play()
			debris:AddItem(part, 0.07)
		else
			tracer.part:Destroy()
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local distance = (camera.CFrame.Position - position).Magnitude
	local mine = own and model == own.model
	if distance > 1000 and not mine then return end
	local socket = anchor(position, normal)
	if distance < 1000 then sound(socket, metal[material] and "HitMetal" or "HitGround") end
	local dust = emitter(socket,"Impact")
	local close = distance < 420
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

local function impact(id,position,normal,material,model)
	local tracer = tracers[id]
	if tracer and tracer.launch and cameraControl.isScoped() then
		local length = (position - tracer.origin).Magnitude
		local age = math.max(0,workspace:GetServerTimeNow() - tracer.received)
		local flight = length / tracer.velocity.Magnitude
		local from = visualTime(tracer,age)
		if length > 2 and from < flight then
			local duration = math.clamp(math.max(0.095 - age,flight - from),0.012,0.095)
			tracer.hitAge,tracer.hitFrom = age,from
			tracer.finishDuration,tracer.hitTime = duration,flight
			task.delay(duration,finishImpact,id,position,normal,material,model)
			return
		end
	end
	finishImpact(id,position,normal,material,model)
end

function controller.detach()
	lastRequest = -1
	own = nil
	if gui then gui:Destroy() end
	gui = nil
	circle = nil
	layers, dot = nil, nil
end

function controller.attach(rig, config)
	controller.detach()
	if not config.firepower.apfsds then return end
	own = {rig = rig, aimTime = config.firepower.aimTime, dispersion = config.firepower.dispersion, root = rig.root, turret = rig.turret, model = rig.model, reload = config.firepower.reloadTime}
	own.sightParams = RaycastParams.new()
	own.sightParams.FilterDescendantsInstances = {rig.model}
	own.sightParams.IgnoreWater = true
	gui = Instance.new("ScreenGui")
	gui.Name = "ChampionSight"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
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
		local item = tracks[model]
		if item then
			if item.motor then item.motor:Destroy() end
			for _,gas in ipairs(item.exhaust) do gas:Destroy() end
			for _,socket in ipairs(item.sockets) do socket:Destroy() end
		end
		tracks[model] = nil
	end)
	for _, model in ipairs(vehicles:GetChildren()) do track(model) end
	if glowTemplate.Image ~= "" then
		task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync({glowTemplate}) end)
		end)
	end
	run:BindToRenderStep("ChampionTracers",Enum.RenderPriority.Camera.Value + 4,renderShots)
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
		net.unreliableEvent("ChampionDispersion").OnClientEvent:Connect(function(model, value, stamp, goal, firedAt, peak)
			if own and own.model == model and stamp >= (own.stamp or 0) then
				beginBloom(firedAt,peak,workspace:GetServerTimeNow())
				own.stamp = stamp
				targetBloom = math.clamp(value,0,3)
				own.bloomGoal = goal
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