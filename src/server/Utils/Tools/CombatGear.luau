local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local HerculesSkill = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("Npc"):WaitForChild("HerculesSkill"))

local Assets = ReplicatedStorage:WaitForChild("Assets")

local WELD_NAME = "GearWeld"
local CHECK_INTERVAL = 2

local GEAR_NAMES = { "HerculesGear", "AresGear", "PoseidonGear" }

local CombatGear = {}

local Registry = {}
local Watchdog = nil
local WatchClock = 0

local function getGearFolder()
	return Assets:FindFirstChild("Gear")
end

local function findSource(sourceNames)
	local folder = getGearFolder()
	if not folder then
		return nil
	end

	for _, name in ipairs(sourceNames) do
		local found = folder:FindFirstChild(name)
		if found and (found:IsA("Model") or found:IsA("Folder")) then
			return found
		end
	end

	return nil
end

local function readBase(source, gear)
	local base = {}

	for partName in pairs(gear) do
		local part = source:FindFirstChild(partName, true)
		if part and part:IsA("BasePart") then
			local info = { Size = part.Size, Attachments = {} }

			local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
			if mesh then
				info.MeshScale = mesh.Scale
			end

			for _, item in ipairs(part:GetChildren()) do
				if item:IsA("Attachment") then
					info.Attachments[item.Name] = item.Position
				end
			end

			base[partName] = info
		end
	end

	return base
end

local function resolveLimb(char, names)
	for _, name in ipairs(names) do
		local limb = char:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			return limb
		end
	end
	return nil
end

local function fitPart(part, limb, info, entry)
	if not (part.Parent and limb.Parent) then
		return
	end

	local factor = limb.Size.Y / 2
	if factor ~= factor or factor <= 0 or factor == math.huge then
		factor = 0.5
	end

	local scale = (entry.Scale or 1) * factor

	if info.Size then
		part.Size = Vector3.new(
			math.max(info.Size.X * scale, 0.05),
			math.max(info.Size.Y * scale, 0.05),
			math.max(info.Size.Z * scale, 0.05)
		)
	end

	local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
	if mesh and info.MeshScale then
		mesh.Scale = info.MeshScale * scale
	end

	for _, item in ipairs(part:GetChildren()) do
		if item:IsA("Attachment") then
			local basePos = info.Attachments and info.Attachments[item.Name]
			if basePos then
				item.Position = basePos * scale
			end
		end
	end

	local pos = (entry.Pos or Vector3.zero) * scale
	pos += Vector3.new(0, -(entry.Drop or 0) * factor, -(entry.Forward or 0) * factor)

	local rot = entry.Rot or Vector3.zero
	local offset = CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)

	local weld = part:FindFirstChild(WELD_NAME)
	if weld and weld:IsA("Weld") then
		weld.Part0 = limb
		weld.Part1 = part
		weld.C0 = offset
		weld.C1 = CFrame.new()
	end

	part.CFrame = limb.CFrame * offset
end

local function getDamage(plr)
	local value = plr:GetAttribute("Damage")
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value <= 0 then
		return 1
	end
	return value
end

local function startWatchdog()
	if Watchdog and Watchdog.Connected then
		return
	end

	Watchdog = RunService.Heartbeat:Connect(function(dt)
		WatchClock += dt
		if WatchClock < CHECK_INTERVAL then
			return
		end
		WatchClock = 0

		for index = #Registry, 1, -1 do
			local state = Registry[index]
			if not state.tool or not state.tool:IsDescendantOf(game) then
				table.remove(Registry, index)
			else
				pcall(state.verify)
			end
		end
	end)
end

function CombatGear.Bind(config)
	local tool = config.tool
	local skill = config.skill
	local gearName = config.gearName
	local sourceNames = config.sourceNames or { gearName }
	local profile = config.profile
	local gear = config.gear
	local cooldown = config.cooldown or 2
	local equipGuard = config.equipGuard or 0.2

	local legacy = {}
	for _, name in ipairs(config.legacyWelds or {}) do
		legacy[name] = true
	end

	local state = {
		tool = tool,
		generation = 0,
		current = nil,
	}

	local bonds = {}
	local source = nil
	local base = nil
	local lastFire = 0
	local equipTime = 0
	local attach

	local function clearBonds()
		for _, connection in ipairs(bonds) do
			if connection.Connected then
				connection:Disconnect()
			end
		end
		bonds = {}
	end

	local function refreshSource()
		local found = findSource(sourceNames)
		if not found then
			source = nil
			base = nil
			return false
		end

		if found ~= source or not base then
			source = found
			base = readBase(found, gear)
		end

		return true
	end

	local function removeGear(char, allNames)
		if not char then
			return
		end

		local names = allNames and GEAR_NAMES or { gearName }

		for _, name in ipairs(names) do
			while true do
				local old = char:FindFirstChild(name)
				if not old then
					break
				end
				old:Destroy()
			end
		end

		for _, descendant in ipairs(char:GetDescendants()) do
			if descendant:IsA("Weld") and legacy[descendant.Name] then
				descendant:Destroy()
			end
		end
	end

	local function detach(char, allNames)
		clearBonds()
		removeGear(char, allNames)
	end

	local function prepare(char)
		task.spawn(function()
			pcall(HerculesSkill.Prepare, char, true, profile)
		end)
	end

	local function isEquipped(char)
		if not char or not char.Parent then
			return false
		end
		if tool.Parent ~= char then
			return false
		end

		local plr = Players:GetPlayerFromCharacter(char)
		if not plr or plr.Character ~= char then
			return false
		end

		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return false
		end

		return true
	end

	local function gearIsHealthy(char)
		local model = char:FindFirstChild(gearName)
		if not model then
			return false
		end

		for partName, entry in pairs(gear) do
			local part = model:FindFirstChild(partName, true)
			if not part or not part:IsA("BasePart") then
				return false
			end

			local weld = part:FindFirstChild(WELD_NAME)
			if not weld or not weld:IsA("Weld") then
				return false
			end

			local limb = resolveLimb(char, entry.Limbs)
			if not limb or weld.Part0 ~= limb or weld.Part1 ~= part then
				return false
			end
		end

		return true
	end

	attach = function(char, generation)
		if generation ~= state.generation then
			return
		end
		if not isEquipped(char) then
			return
		end

		detach(char, true)

		if not refreshSource() then
			local folder = getGearFolder()
			if folder then
				table.insert(bonds, folder.ChildAdded:Connect(function(child)
					if table.find(sourceNames, child.Name) then
						task.defer(attach, char, generation)
					end
				end))
			end
			return
		end

		local ok, clone = pcall(function()
			return source:Clone()
		end)

		if not ok or not clone then
			return
		end

		clone.Name = gearName

		for partName, entry in pairs(gear) do
			local part = clone:FindFirstChild(partName, true)
			local info = base[partName]
			local limb = resolveLimb(char, entry.Limbs)

			if part and part:IsA("BasePart") and info and limb then
				part.Anchored = false
				part.Massless = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false

				for _, item in ipairs(part:GetChildren()) do
					if item:IsA("Weld") or item:IsA("WeldConstraint") or item:IsA("Motor6D") then
						item:Destroy()
					end
				end

				local weld = Instance.new("Weld")
				weld.Name = WELD_NAME
				weld.Part0 = limb
				weld.Part1 = part
				weld.Parent = part

				fitPart(part, limb, info, entry)

				table.insert(bonds, limb:GetPropertyChangedSignal("Size"):Connect(function()
					fitPart(part, limb, info, entry)
				end))
			elseif part then
				part:Destroy()
			end
		end

		clone.Parent = char

		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(bonds, root:GetPropertyChangedSignal("Size"):Connect(function()
				task.defer(attach, char, generation)
			end))
		end

		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			local heightScale = hum:FindFirstChild("BodyHeightScale")
			if heightScale and heightScale:IsA("NumberValue") then
				table.insert(bonds, heightScale.Changed:Connect(function()
					task.defer(attach, char, generation)
				end))
			end

			table.insert(bonds, hum.Died:Connect(function()
				if generation == state.generation then
					detach(char, false)
				end
			end))
		end

		local folder = getGearFolder()
		if folder then
			table.insert(bonds, folder.ChildAdded:Connect(function(child)
				if child.Name == sourceNames[1] and child ~= source then
					task.defer(attach, char, generation)
				end
			end))
		end

		prepare(char)
	end

	state.verify = function()
		local char = state.current

		if not char or not isEquipped(char) then
			return
		end

		if not gearIsHealthy(char) then
			state.generation += 1
			attach(char, state.generation)
			return
		end

		prepare(char)
	end

	tool.Equipped:Connect(function()
		local char = tool.Parent
		if not char or not char:IsA("Model") then
			return
		end
		if not isEquipped(char) then
			return
		end

		state.current = char
		state.generation += 1
		equipTime = os.clock()

		attach(char, state.generation)
	end)

	tool.Unequipped:Connect(function()
		state.generation += 1
		detach(state.current, false)
		state.current = nil
	end)

	tool.AncestryChanged:Connect(function()
		if not tool:IsDescendantOf(game) then
			state.generation += 1
			detach(state.current, false)
			state.current = nil
			clearBonds()
		end
	end)

	skill.OnServerEvent:Connect(function(plr, aim)
		local char = tool.Parent
		if not char or not char:IsA("Model") then
			return
		end
		if Players:GetPlayerFromCharacter(char) ~= plr or plr.Character ~= char then
			return
		end

		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or hum.Health <= 0 or not root then
			return
		end

		local now = os.clock()

		if state.current ~= char then
			state.current = char
			state.generation += 1
			equipTime = now
			attach(char, state.generation)
		end

		if now - equipTime < equipGuard then
			return
		end
		if now - lastFire < cooldown then
			return
		end
		lastFire = now

		local direction
		if typeof(aim) == "Vector3" then
			local flat = Vector3.new(aim.X, 0, aim.Z)
			if flat.Magnitude == flat.Magnitude and flat.Magnitude > 0.05 and flat.Magnitude < math.huge then
				direction = flat.Unit
			end
		end

		if not direction then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			direction = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
		end

		pcall(HerculesSkill.Fire, char, plr, getDamage(plr), direction, profile)
	end)

	table.insert(Registry, state)
	startWatchdog()
end

return CombatGear