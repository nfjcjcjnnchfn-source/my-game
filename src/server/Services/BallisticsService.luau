local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local net = require(shared.Net)
local units = require(shared.Modules.Units)
local vehicles = require(script.Parent.VehicleService)
local turrets = require(script.Parent.TurretService)
local service = {}
local states, shots = {}, {}
local random = Random.new()
local effect
local serial = 0

local marks = {}
local active = 0
local terrain = workspace.Terrain
local basalt = Enum.Material.Basalt
local nextMark = 0
local spreadEvent

local function restore(mark)
	local materials, density = terrain:ReadVoxels(mark.region, 4)
	local changed = false
	for _, cell in ipairs(mark.cells) do
		local x,y,z = cell[1],cell[2],cell[3]
		if materials[x][y][z] == basalt and math.abs(density[x][y][z] - cell[5]) < 0.001 then
			materials[x][y][z] = cell[4]
			changed = true
		end
	end
	if changed then terrain:WriteVoxels(mark.region, 4, materials, density) end
end

local function expire(mark, attempt)
	if marks[mark.key] ~= mark then return end
	local ok, err = pcall(restore, mark)
	if not ok then
		warn("Champion Terrain restore",err)
		if attempt < 4 then
			task.delay(5, expire, mark, attempt + 1)
			return
		end
	end
	marks[mark.key] = nil
	active = active - 1
end

local function paint(position, normal)
	local now = os.clock()
	if active >= 96 or now < nextMark then return end
	local gx,gz = math.floor(position.X / 24), math.floor(position.Z / 24)
	local key = Vector3.new(gx, 0, gz)
	local nearby = 0
	for x = gx - 3, gx + 3 do
		for z = gz - 3, gz + 3 do
			local old = marks[Vector3.new(x, 0, z)]
			if old then
				local dist = (old.position - position).Magnitude
				if old.key == key or dist < 22 then return end
				if dist < 64 then nearby = nearby + 1 end
			end
		end
	end
	if nearby >= 5 then return end
	nextMark = now + 0.12
	local extent = Vector3.new(8, 8, 8)
	local region = Region3.new(position - extent, position + extent):ExpandToGrid(4)
	local materials, density = terrain:ReadVoxels(region, 4)
	local start = region.CFrame.Position - region.Size * 0.5 - Vector3.one * 2
	local cells = {}
	for x, plane in ipairs(materials) do
		for y, row in ipairs(plane) do
			for z, material in ipairs(row) do
				if material == Enum.Material.Water then return end
				local fill = density[x][y][z]
				if fill > 0 and material ~= Enum.Material.Air and material ~= basalt then
					local delta = start + Vector3.new(x,y,z) * 4 - position
					local depth = delta:Dot(normal)
					local radius = (delta - normal * depth).Magnitude
					if depth >= -4.1 and depth <= 2.2 and radius <= 6.4 + math.noise(gx + x * 0.7, gz + z * 0.7) then
						table.insert(cells,{x,y,z,material,fill})
						row[z] = basalt
					end
				end
			end
		end
	end
	if #cells == 0 then return end
	terrain:WriteVoxels(region, 4, materials, density)
	local mark = {key = key, position = position, region = region, cells = cells}
	marks[key] = mark
	active = active + 1
	task.delay(150, expire, mark, 1)
end

local function scorch(hit)
	if hit.Instance == terrain and hit.Normal.Y > 0.38 then
		local ok, err = pcall(paint, hit.Position, hit.Normal)
		if not ok then warn("Champion Terrain",err) end
	end
end

local function register(player, rig)
	local gun = vehicles.getConfig(rig.vehicleId).firepower
	if not gun.apfsds or not rig.muzzle then return end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {rig.model}
	params.IgnoreWater = true
	states[player] = {
		rig = rig, gun = gun, params = params, ready = 0, request = -1,
		sent = -1, nextSync = 0, ammo = gun.ammoCapacity, bloom = 0, untilTime = 0, debt = 0
	}
	rig.model:SetAttribute("Ammo", gun.ammoCapacity)
	rig.model:SetAttribute("CoolantEnd", 0)
	rig.model:SetAttribute("Health", vehicles.getConfig(rig.vehicleId).survivability.health)
	rig.model:SetAttribute("ReloadEnd", 0)
end

local function damage(hit, velocity, shell, distance)
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	if not model or model.Parent ~= workspace:FindFirstChild("Vehicles") then return end
	local owner = game:GetService("Players"):GetPlayerByUserId(model:GetAttribute("OwnerUserId") or 0)
	local target = owner and vehicles.getRig(owner)
	if not target or target.model ~= model then return end
	local hp = model:GetAttribute("Health")
	if not hp or hp <= 0 then return end
	local stats = vehicles.getConfig(target.vehicleId).survivability
	local upper = hit.Instance == target.turret or hit.Instance == target.gun
	local armor = upper and stats.turretArmor or stats.hullArmor
	local front = upper and -target.turret.CFrame.LookVector or target.root.CFrame.LookVector
	local facing = front:Dot(hit.Normal)
	local thickness = facing > 0.55 and armor.front or (facing < -0.55 and armor.rear or armor.side)
	local localPos = target.root.CFrame:PointToObjectSpace(hit.Position)
	if not upper and facing > 0.55 and localPos.Y < 0.35 then thickness = thickness * 0.68 end
	if hit.Instance == target.gun then thickness = 110 end
	local incidence = math.max(0.05, -velocity.Unit:Dot(hit.Normal))
	local penetration = shell.penetration - 16 * math.clamp((distance - 100) / 400, 0, 1)
	if thickness / incidence > penetration then return end
	local amount = random:NextInteger(shell.minDamage, shell.maxDamage)
	model:SetAttribute("Health", math.max(0, hp - amount))
	if hp <= amount then
		task.defer(function()
			if vehicles.getRig(owner) == target then vehicles.despawn(owner) end
		end)
	end
end

local function fire(player, model)
	local entry = states[player]
	if not entry or entry.rig.model ~= model or entry.ammo <= 0 then return end
	local now = workspace:GetServerTimeNow()
	if now < entry.ready or now - entry.request < 0.12 then return end
	entry.request = now
	local rig = entry.rig
	local state = turrets.getState(player)
	if not state or vehicles.getRig(player) ~= rig or not model:IsDescendantOf(workspace) or rig.root.Anchored then return end
	local joint = rig.hull.CFrame * rig.turretMotor.C0 * CFrame.Angles(0, state.yaw, 0)
		* state.turretToGunJoint * CFrame.Angles(state.pitch, 0, 0)
	local muzzle = joint * rig.gunMotor.C1:Inverse() * rig.muzzle.CFrame
	local gun = entry.gun
	local shell = gun.apfsds
	local angle = random:NextNumber(0, math.pi * 2)
	local radius = random:NextNumber() * gun.dispersion * (1 + entry.bloom) / 100
	local direction = muzzle:VectorToWorldSpace(Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, -1)).Unit
	local velocity = direction * units.metersToStuds(shell.speed)
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	local obstruction = workspace:Raycast(joint.Position, muzzle.Position - joint.Position, entry.params)
	local origin = obstruction and obstruction.Position or muzzle.Position
	local boosted = now < entry.untilTime
	local reload = gun.reloadTime
	if boosted then
		reload = reload * 0.5
		entry.debt = entry.debt + 1
	else
		reload = reload + entry.debt * 1.5
		entry.debt = 0
	end
	entry.ready = now + reload
	entry.ammo = entry.ammo - 1
	entry.bloom = boosted and 1.5 or 3
	entry.settleAt = now + 0.18
	entry.nextSync = 0
	entry.sent = -1
	model:SetAttribute("ReloadEnd", entry.ready)
	model:SetAttribute("Ammo", entry.ammo)
	serial = serial + 1
	effect:FireAllClients("shot", serial, model, origin, velocity, gravity, now, gun.recoil, shell.range / shell.speed, entry.ready, entry.ammo)
	if obstruction then
		damage(obstruction, velocity, shell, 0)
		scorch(obstruction)
		effect:FireAllClients("impact", serial, origin, obstruction.Normal, obstruction.Material)
		return
	end
	table.insert(shots, {
		id = serial, shell = shell, start = origin, stamp = now, position = origin, velocity = velocity, gravity = gravity,
		params = entry.params, remaining = shell.range / shell.speed
	})
end

local function update(dt)
	local now = workspace:GetServerTimeNow()
	for player, entry in pairs(states) do
		local root = entry.rig.root
		local state = turrets.getState(player)
		if state then
			local motion = root.AssemblyLinearVelocity.Magnitude * 0.043 + root.AssemblyAngularVelocity.Magnitude * 1.4
				+ math.abs(state.yawSpeed) * 1.6 + math.abs(state.pitchSpeed) * 1.1
			local goal = math.min(motion, 3)
			if now < (entry.settleAt or 0) then goal = math.max(goal,entry.bloom) end
			local rate = goal > entry.bloom and 8 or 3 / math.max(0.1,entry.gun.aimTime)
			entry.bloom = entry.bloom + (goal - entry.bloom) * (1 - math.exp(-dt * rate))
			if now >= entry.nextSync then
				local value = math.floor(entry.bloom * 80 + 0.5)
				if entry.sent ~= value or now >= (entry.refresh or 0) then
					spreadEvent:FireClient(player, entry.rig.model, value, now)
					entry.sent, entry.refresh = value, now + 0.6
				end
				entry.nextSync = now + 0.08
			end
		end
	end
	for i = #shots, 1, -1 do
		local shot = shots[i]
		local pending = math.min(math.max(0, now - shot.stamp), shot.remaining)
		shot.stamp = now
		while pending > 0 do
			local step = math.min(pending, 1/30)
			local travel = (shot.velocity + shot.gravity * (step * 0.5)) * step
			local hit = workspace:Raycast(shot.position, travel, shot.params)
			if hit then
				damage(hit, shot.velocity, shot.shell, units.studsToMeters((hit.Position - shot.start).Magnitude))
				scorch(hit)
				effect:FireAllClients("impact", shot.id, hit.Position, hit.Normal, hit.Material)
				shot.remaining = 0
				break
			end
			shot.position = shot.position + travel
			shot.velocity = shot.velocity + shot.gravity * step
			shot.remaining = shot.remaining - step
			pending = pending - step
		end
		if shot.remaining <= 1e-7 then
			shots[i] = shots[#shots]
			shots[#shots] = nil
		end
	end
end

function service.start()
	spreadEvent = net.unreliableEvent("ChampionDispersion")
	effect = net.remoteEvent(net.names.shotEffect)
	net.remoteEvent("ChampionLock").OnServerEvent:Connect(function(player, model, locked)
		local entry = states[player]
		if not entry or entry.rig.model ~= model or type(locked) ~= "boolean" then return end
		local state = turrets.getState(player)
		if state then state.locked = locked end
	end)
	net.remoteEvent("ChampionCoolant").OnServerEvent:Connect(function(player, model)
		local entry = states[player]
		if not entry or entry.rig.model ~= model or entry.untilTime > 0 then return end
		entry.untilTime = workspace:GetServerTimeNow() + 25
		model:SetAttribute("CoolantEnd", entry.untilTime)
	end)
	vehicles.onSpawned(register)
	vehicles.onRemoved(function(player, rig)
		if states[player] and states[player].rig == rig then states[player] = nil end
	end)
	net.remoteEvent(net.names.fire).OnServerEvent:Connect(fire)
	run.Heartbeat:Connect(update)
end

return service