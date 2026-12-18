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
local spreadEvent

local soils = {
	[Enum.Material.Grass] = true, [Enum.Material.Sandstone] = true,
	[Enum.Material.Limestone] = true, [Enum.Material.Rock] = true,
	[Enum.Material.Slate] = true, [Enum.Material.CrackedLava] = true,
	[Enum.Material.Pavement] = true, [Enum.Material.Asphalt] = true,
	[Enum.Material.Concrete] = true, [Enum.Material.Cobblestone] = true,
	[Enum.Material.Sand] = true, [Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true, [Enum.Material.Snow] = true,
	[Enum.Material.LeafyGrass] = true, [Enum.Material.Salt] = true
}
local channels = {"SolidMaterial","SolidOccupancy","LiquidOccupancy"}
local canReadIndex
local function readGround(region)
	local data = terrain:ReadVoxelChannels(region,4,channels)
	if canReadIndex ~= false then
		local ok, result = pcall(terrain.ReadVoxelChannels,terrain,region,4,{"SolidMaterialIndex"})
		if ok and result.SolidMaterialIndex then
			canReadIndex = true
			return data,result.SolidMaterialIndex
		end
		if canReadIndex then error("Terrain material index unavailable") end
		canReadIndex = false
	end
	return data,nil
end

local function writeCell(cell,restore)
	local payload
	if restore and cell.index ~= nil then
		payload = {SolidMaterialIndex = {{{cell.index}}}}
	else
		payload = {SolidMaterial = {{{restore and cell.material or basalt}}}}
	end
	terrain:WriteVoxelChannels(cell.region,4,payload)
end

local function restoreCells(mark)
	local data = terrain:ReadVoxelChannels(mark.region,4,channels)
	for _,cell in ipairs(mark.cells) do
		local x,y,z = cell.x,cell.y,cell.z
		if cell.written and data.SolidMaterial[x][y][z] == basalt
			and math.abs(data.SolidOccupancy[x][y][z] - cell.fill) < 0.001
			and data.LiquidOccupancy[x][y][z] == 0 then
			writeCell(cell,true)
			cell.written = false
		end
	end
end

local function expire(mark,attempt)
	if marks[mark.key] ~= mark then return end
	local ok, problem = pcall(restoreCells,mark)
	if not ok then
		warn("Champion restore",problem)
		if attempt < 4 then
			task.delay(5,expire,mark,attempt + 1)
			return
		end
	end
	marks[mark.key] = nil
	active = active - 1
end

local soft = {
	[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
	[Enum.Material.Mud] = true, [Enum.Material.Ground] = true,
	[Enum.Material.Sand] = true, [Enum.Material.Snow] = true, [Enum.Material.Salt] = true
}
local function collectCells(position,normal,material)
	local extent = Vector3.new(7,7,7)
	local region = Region3.new(position - extent,position + extent):ExpandToGrid(4)
	local data, indices = readGround(region)
	local origin = region.CFrame.Position - region.Size * 0.5
	local cells = {}
	for x,plane in ipairs(data.SolidMaterial) do
		for z = 1,#plane[1] do
			for y = #plane,1,-1 do
				local fill = data.SolidOccupancy[x][y][z]
				local soil = plane[y][z]
				if fill > 0 and data.LiquidOccupancy[x][y][z] == 0 and soils[soil]
					and (soil == material or (soft[material] and soft[soil])) then
					local low = origin + Vector3.new(x-1,y-1,z-1) * 4
					local delta = low + Vector3.new(2,2,2) - position
					local depth = delta:Dot(normal)
					local radius = (delta - normal * depth).Magnitude
					local exposed = y == #plane or data.SolidOccupancy[x][y+1][z] < 0.5
					if depth >= -4.1 and depth <= 2.8 and radius <= 5.85
						and (normal.Y < 0.7 or exposed or fill < 0.99)
						and (y == #plane or data.LiquidOccupancy[x][y+1][z] == 0) then
						table.insert(cells,{
							x=x,y=y,z=z,material=soil,fill=fill,
							index=indices and indices[x][y][z],
							region=Region3.new(low,low + Vector3.new(4,4,4))
						})
					end
				end
			end
		end
	end
	return region,cells
end

local function paint(position, normal, material)
	if active >= 96 then return end
	local key = position
	local nearby = 0
	for _,old in pairs(marks) do
		local dist = (old.position - position).Magnitude
		if dist < 22 then return end
		if dist < 64 then nearby = nearby + 1 end
	end
	if nearby >= 5 then return end
	local region,cells = collectCells(position,normal,material)
	if #cells == 0 then
		if script:GetAttribute("DebugTerrain") then warn("Champion: no matching dry surface",material,position) end
		return
	end
	local mark = {key=key,position=position,region=region,cells=cells}
	marks[key] = mark
	active = active + 1
	for _, cell in ipairs(cells) do
		local ok, problem = pcall(writeCell,cell,false)
		if not ok then
			expire(mark,1)
			warn("Champion impact",problem)
			return
		end
		cell.written = true
	end
	if script:GetAttribute("DebugTerrain") then
		local check = terrain:ReadVoxelChannels(region,4,channels)
		local count = 0
		for _,cell in ipairs(cells) do
			if check.SolidMaterial[cell.x][cell.y][cell.z] == basalt then count = count + 1 end
		end
		print("Champion Basalt",material,position,count,#cells)
	end
	task.delay(150,expire,mark,1)
end

local function scorch(hit)
	if script:GetAttribute("DebugTerrain") then print("Champion hit",hit.Instance,hit.Material,hit.Position) end
	if hit.Instance == terrain and soils[hit.Material] then
		local ok, err = pcall(paint, hit.Position, hit.Normal, hit.Material)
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
	entry.firedAt, entry.peak = now, entry.bloom
	entry.settleAt = now + 0.16
	entry.nextSync = 0
	entry.sent = -1
	model:SetAttribute("ReloadEnd", entry.ready)
	model:SetAttribute("Ammo", entry.ammo)
	serial = serial + 1
	effect:FireAllClients("shot", serial, model, origin, velocity, gravity, now, gun.recoil, shell.range / shell.speed, entry.ready, entry.ammo, entry.peak)
	if obstruction then
		damage(obstruction, velocity, shell, 0)
		scorch(obstruction)
		effect:FireAllClients("impact", serial, origin, obstruction.Normal, obstruction.Material, model)
		return
	end
	table.insert(shots, {
		id = serial, model = model, shell = shell, start = origin, stamp = now, position = origin, velocity = velocity, gravity = gravity,
		params = entry.params, remaining = shell.range / shell.speed
	})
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

local function update(dt)
	local now = workspace:GetServerTimeNow()
	for player, entry in pairs(states) do
		local root = entry.rig.root
		local state = turrets.getState(player)
		if state then
			local motion = root.AssemblyLinearVelocity.Magnitude * 0.043 + root.AssemblyAngularVelocity.Magnitude * 1.4
				+ math.abs(state.yawSpeed) * 1.6 + math.abs(state.pitchSpeed) * 1.1
			if motion > 0.045 then
				entry.moving = true
			elseif motion < 0.023 then
				entry.moving = false
			end
			local goal = entry.moving and math.clamp(motion - 0.023,0,3) or 0
			local step = math.min(dt,math.max(0,now - (entry.settleAt or 0)))
			entry.bloom = advance(entry.bloom,goal,step,entry.gun.aimTime)
			if now >= entry.nextSync then
				local value = entry.bloom
				if math.abs(entry.sent-value) > 0.002 or math.abs((entry.goal or -1) - goal) > 0.004 or (goal == 0 and entry.goal ~= 0) or now >= (entry.refresh or 0) then
					spreadEvent:FireClient(player, entry.rig.model, value, now, goal, entry.firedAt, entry.peak)
					entry.goal = goal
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
				effect:FireAllClients("impact", shot.id, hit.Position, hit.Normal, hit.Material, shot.model)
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