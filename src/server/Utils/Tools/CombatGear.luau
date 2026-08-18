local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local HerculesSkill = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("Npc"):WaitForChild("HerculesSkill"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local WELD_NAME = "GearWeld"

local CombatGear = {}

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
			local info = { Size = part.Size }
			local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
			if mesh then
				info.MeshScale = mesh.Scale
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
	local scale = (entry.Scale or 1) * factor
	if info.Size then
		part.Size = info.Size * scale
	end
	local mesh = part:FindFirstChildWhichIsA("SpecialMesh")
	if mesh and info.MeshScale then
		mesh.Scale = info.MeshScale * scale
	end
	local pos = (entry.Pos or Vector3.zero) * scale
	pos += Vector3.new(0, -(entry.Drop or 0) * factor, -(entry.Forward or 0) * factor)
	local rot = entry.Rot or Vector3.zero
	local offset = CFrame.new(pos) * CFrame.Angles(rot.X, rot.Y, rot.Z)
	local weld = part:FindFirstChild(WELD_NAME)
	if weld and weld:IsA("Weld") then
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

	local bonds = {}
	local current = nil
	local source = nil
	local base = nil
	local lastFire = 0
	local equipTime = 0
	local attach

	local function clearBonds()
		for _, connection in ipairs(bonds) do
			connection:Disconnect()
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
		if found ~= source then
			source = found
			base = readBase(found, gear)
		end
		return true
	end

	local function removeGear(char)
		if not char then
			return
		end
		while true do
			local old = char:FindFirstChild(gearName)
			if not old then
				break
			end
			old:Destroy()
		end
		for _, descendant in ipairs(char:GetDescendants()) do
			if descendant:IsA("Weld") and legacy[descendant.Name] then
				descendant:Destroy()
			end
		end
	end

	local function detach(char)
		clearBonds()
		removeGear(char)
	end

	local function prepare(char)
		task.spawn(function()
			pcall(HerculesSkill.Prepare, char, true, profile)
		end)
	end

	attach = function(char)
		if not char or not char.Parent then
			return
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
		detach(char)
		if not refreshSource() then
			local folder = getGearFolder()
			if folder then
				table.insert(bonds, folder.ChildAdded:Connect(function(child)
					if table.find(sourceNames, child.Name) then
						task.defer(attach, char)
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
				task.defer(attach, char)
			end))
		end
		local heightScale = hum:FindFirstChild("BodyHeightScale")
		if heightScale and heightScale:IsA("NumberValue") then
			table.insert(bonds, heightScale.Changed:Connect(function()
				task.defer(attach, char)
			end))
		end
		table.insert(bonds, hum.Died:Connect(function()
			detach(char)
		end))
		local folder = getGearFolder()
		if folder then
			table.insert(bonds, folder.ChildAdded:Connect(function(child)
				if child.Name == sourceNames[1] and child ~= source then
					task.defer(attach, char)
				end
			end))
		end
		prepare(char)
	end

	tool.Equipped:Connect(function()
		local char = tool.Parent
		if not char or not char:IsA("Model") then
			return
		end
		local plr = Players:GetPlayerFromCharacter(char)
		if not plr or plr.Character ~= char then
			return
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
		current = char
		equipTime = os.clock()
		attach(char)
	end)

	tool.Unequipped:Connect(function()
		detach(current)
		current = nil
	end)

	tool.AncestryChanged:Connect(function()
		if not tool:IsDescendantOf(game) then
			detach(current)
			current = nil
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
		if now - equipTime < equipGuard then
			return
		end
		if now - lastFire < cooldown then
			return
		end
		lastFire = now
		if current ~= char then
			current = char
			attach(char)
		end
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
end

return CombatGear