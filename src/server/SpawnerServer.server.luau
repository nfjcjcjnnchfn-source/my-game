local replicatedstorage = game:GetService("ReplicatedStorage")
local serverstorage = game:GetService("ServerStorage")
local marketplaceservice = game:GetService("MarketplaceService")
local physicsservice = game:GetService("PhysicsService")
local players = game:GetService("Players")

local config = require(replicatedstorage:WaitForChild("CarSpawnerConfig")).Server

local vehicles = serverstorage:WaitForChild("Vehicles")
local ids = {}
local cars = {}
local categories = {}

local placeholder = "rbxassetid://75350109522693"
local jump_power = config.PreActionJumpPower or 50
local jump_wait = config.PreActionJumpWait or 0.15

local function clean(text)
	text = tostring(text or "")
	text = string.lower(text)
	text = string.gsub(text, ":", "")
	text = string.gsub(text, "_", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return text
end

local function asset(text)
	text = tostring(text or "")
	text = string.gsub(text, "%s+", "")

	if text == "" or text == "0" or text == "rbxassetid://0" then
		return placeholder
	end

	if string.find(text, "rbxassetid://", 1, true) then
		return text
	end

	if tonumber(text) then
		return "rbxassetid://" .. text
	end

	return text
end

local function ensure(classname, name)
	local item = replicatedstorage:FindFirstChild(name)

	if item and item.ClassName ~= classname then
		item:Destroy()
		item = nil
	end

	if not item then
		item = Instance.new(classname)
		item.Name = name
		item.Parent = replicatedstorage
	end

	return item
end

local function clearfolder(name)
	local item = ensure("Folder", name)

	for _, child in ipairs(item:GetChildren()) do
		child:Destroy()
	end

	return item
end

local function collisions()
	pcall(function()
		physicsservice:RegisterCollisionGroup("RaceCars")
	end)

	pcall(function()
		physicsservice:RegisterCollisionGroup("Bike Grips")
	end)

	pcall(function()
		physicsservice:CollisionGroupSetCollidable("RaceCars", "RaceCars", false)
	end)

	pcall(function()
		physicsservice:CollisionGroupSetCollidable("Bike Grips", "RaceCars", false)
	end)

	pcall(function()
		physicsservice:CollisionGroupSetCollidable("Bike Grips", "Bike Grips", false)
	end)
end

local function setcollision(object)
	if object:IsA("BasePart") then
		object.CollisionGroup = "RaceCars"
	end

	for _, child in ipairs(object:GetChildren()) do
		setcollision(child)
	end
end

local function applycollision(model)
	setcollision(model)

	model.DescendantAdded:Connect(function(object)
		if object:IsA("BasePart") then
			object.CollisionGroup = "RaceCars"
		end
	end)
end

local blocked = {
	Script = true,
	LocalScript = true,
	ModuleScript = true,
	Sound = true,
	ParticleEmitter = true,
	Trail = true,
	Beam = true,
	Fire = true,
	Smoke = true,
	Sparkles = true,
	ProximityPrompt = true,
	ClickDetector = true,
	TouchTransmitter = true,
	BillboardGui = true,
	SurfaceGui = true,
	ScreenGui = true,
	Frame = true,
	TextLabel = true,
	TextButton = true,
	TextBox = true,
	ImageLabel = true,
	ImageButton = true,
	VideoFrame = true,
	ViewportFrame = true,
	Attachment = true,
	WeldConstraint = true,
	Motor6D = true,
	HingeConstraint = true,
	BallSocketConstraint = true,
	PrismaticConstraint = true,
	CylindricalConstraint = true,
	SpringConstraint = true,
	RodConstraint = true,
	RopeConstraint = true,
	AlignPosition = true,
	AlignOrientation = true,
	LinearVelocity = true,
	AngularVelocity = true,
	VectorForce = true,
	BodyVelocity = true,
	BodyGyro = true,
	BodyPosition = true,
	BodyAngularVelocity = true,
	BodyForce = true,
	PackageLink = true,
	Bone = true,
}

local keep = {
	Model = true,
	Folder = true,
	WorldModel = true,
	Part = true,
	MeshPart = true,
	UnionOperation = true,
	CornerWedgePart = true,
	WedgePart = true,
	Seat = true,
	VehicleSeat = true,
	TrussPart = true,
	SpecialMesh = true,
	BlockMesh = true,
	CylinderMesh = true,
	FileMesh = true,
	Decal = true,
	Texture = true,
	SurfaceAppearance = true,
	WrapLayer = true,
	WrapTarget = true,
	Humanoid = true,
	Animator = true,
}

local function listed(list, value)
	if typeof(list) ~= "table" then
		return false
	end

	return table.find(list, value) ~= nil
end

local function emptyfolders(model)
	local changed = true

	while changed do
		changed = false

		for _, item in ipairs(model:GetDescendants()) do
			if item:IsA("Folder") or item:IsA("Model") then
				if item ~= model and #item:GetChildren() == 0 then
					item:Destroy()
					changed = true
				end
			end
		end
	end
end

local function cleanpreview(model)
	local descendants = model:GetDescendants()

	for i = #descendants, 1, -1 do
		local item = descendants[i]

		if not item.Parent then
			continue
		end

		if listed(config.ObjectExceptions, item.ClassName) then
			continue
		end

		if listed(config.AutoDeleteObjects, item.Name) then
			item:Destroy()
			continue
		end

		if blocked[item.ClassName] then
			item:Destroy()
			continue
		end

		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.CastShadow = false
			item.AssemblyLinearVelocity = Vector3.zero
			item.AssemblyAngularVelocity = Vector3.zero
		elseif not keep[item.ClassName] then
			item:Destroy()
		end
	end

	emptyfolders(model)
end

local function recenter(model, source)
	local seat = source:FindFirstChild("DriveSeat", true) or source:FindFirstChild("Driveseat", true)
	local pivot

	if seat and seat:IsA("BasePart") then
		pivot = seat.CFrame
	else
		local cf = source:GetBoundingBox()
		pivot = cf
	end

	local ok = pcall(function()
		model:PivotTo(CFrame.new(Vector3.zero) * CFrame.new(-pivot.Position))
	end)

	if not ok then
		pcall(function()
			model:PivotTo(CFrame.new(Vector3.zero))
		end)
	end
end

local function preview(car)
	local model = car:Clone()
	cleanpreview(model)
	recenter(model, car)
	return model
end

local function jumpclear(player)
	local character = player.Character
	if not character then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	if humanoid.Sit then
		humanoid.Sit = false
	end

	local root = character.PrimaryPart or character:FindFirstChild("HumanoidRootPart")
	if root then
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, jump_power, velocity.Z)
	end

	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end)

	task.wait(jump_wait)
end

local function findcar(id)
	if ids[id] then
		return ids[id]
	end

	if typeof(id) == "string" then
		local number = tonumber(id)

		if number and ids[number] then
			return ids[number]
		end

		for _, car in pairs(ids) do
			if car.Name == id then
				return car
			end

			local vehicleid = car:GetAttribute("VehicleId")

			if vehicleid == id or tostring(vehicleid) == id then
				return car
			end
		end
	end

	if typeof(id) == "number" then
		for _, car in pairs(ids) do
			local vehicleid = car:GetAttribute("VehicleId")

			if vehicleid == id or tonumber(vehicleid) == id then
				return car
			end
		end
	end

	return nil
end

local function canspawn(player, car)
	local category = car:GetAttribute("CarCategory") or car:GetAttribute("VehicleCategory") or "Default"

	if category ~= "Default" and categories[category] ~= nil then
		local info = categories[category]

		if info.CanPlayerSpawn and info.CanPlayerSpawn(player) == false then
			if info.ACCESS == "GAMEPASS" and info.PROMPT_GAMEPASS == true then
				marketplaceservice:PromptGamePassPurchase(player, info.GAMEPASS_ID)
			end

			return false
		end
	end

	return true
end

local function spawncar(player, id)
	if cars[player.UserId] == nil then
		cars[player.UserId] = {}
	end

	local list = cars[player.UserId]

	if #list > 0 and os.time() - list[1].timestamp < config.SpawnerCooldown then
		return false, config.SpawnerCooldown
	end

	local car = findcar(id)
	if not car then
		return false, 0
	end

	if not canspawn(player, car) then
		return false, 0
	end

	local character = player.Character
	if not character or not character.PrimaryPart then
		return false, 0
	end

	jumpclear(player)

	character = player.Character
	if not character or not character.PrimaryPart then
		return false, 0
	end

	if #list >= config.MaxCarsPerPlayer then
		if list[#list] and list[#list].car then
			list[#list].car:Destroy()
		end

		list[#list] = nil
	end

	local newcar = car:Clone()
	local seat = newcar:FindFirstChild("DriveSeat", true) or newcar:FindFirstChild("Driveseat", true)

	if seat and seat:IsA("BasePart") then
		newcar.PrimaryPart = seat
	end

	newcar.Parent = workspace
	applycollision(newcar)

	local distance = config.SpawnerDistance or 20
	local base = character.PrimaryPart.CFrame:ToWorldSpace(CFrame.new(0, 0, -distance))
	local _, y, _ = base:ToOrientation()

	newcar:PivotTo(CFrame.new(base.Position) * CFrame.Angles(0, y + math.rad(180), 0))

	table.insert(list, 1, {
		car = newcar,
		timestamp = os.time(),
	})

	return true, config.SpawnerCooldown
end

local function deletecars(player)
	local list = cars[player.UserId]
	if not list then
		return
	end

	jumpclear(player)

	for _, info in ipairs(list) do
		if info.car then
			info.car:Destroy()
		end
	end

	cars[player.UserId] = {}
end

local function loadcategories()
	table.clear(categories)

	local folder = replicatedstorage:FindFirstChild("CarSpawnerCategories")
	if not folder then
		return
	end

	for _, module in ipairs(folder:GetChildren()) do
		if string.sub(module.Name, 1, 1) == "." then
			continue
		end

		local ok, info = pcall(require, module)

		if ok and type(info) == "table" and info.ATTRIBUTE then
			categories[info.ATTRIBUTE] = info
		end
	end
end

local function categoryname(car)
	local value = car:GetAttribute("VehicleCategory") or car:GetAttribute("CarCategory")

	if typeof(value) ~= "string" or value == "" then
		value = "Default"
	end

	if value ~= "Default" and categories[value] == nil then
		categories[value] = {
			CanPlayerSpawn = function()
				return true
			end,
		}
	end

	car:SetAttribute("CarCategory", value)
	car:SetAttribute("VehicleCategory", value)

	return value
end

local function displayname(car)
	local value = car:GetAttribute("DisplayName")

	if typeof(value) ~= "string" or value == "" then
		value = car.Name
	end

	car:SetAttribute("DisplayName", value)

	return value
end

local function yawoffset(car)
	local value = tonumber(car:GetAttribute("PreviewYawOffset")) or 0
	car:SetAttribute("PreviewYawOffset", value)
	return value
end

local function build()
	table.clear(ids)

	local viewports = clearfolder("SpawnerViewportModels")
	local data = clearfolder("VehicleSpawnerData")

	local list = vehicles:GetChildren()

	table.sort(list, function(a, b)
		return string.lower(a.Name) < string.lower(b.Name)
	end)

	local index = 0

	for _, car in ipairs(list) do
		if not car:IsA("Model") then
			continue
		end

		index += 1

		local name = displayname(car)
		local category = categoryname(car)
		local image = asset(car:GetAttribute("VehicleImage"))
		local offset = yawoffset(car)

		car:SetAttribute("VehicleId", index)
		car:SetAttribute("VehicleImage", image)

		ids[index] = car
		ids[tostring(index)] = car
		ids[name] = car
		ids[car.Name] = car

		local model = preview(car)
		model.Name = name
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:SetAttribute("VehicleId", index)
		model:SetAttribute("DisplayName", name)
		model:SetAttribute("VehicleCategory", category)
		model:SetAttribute("CarCategory", category)
		model:SetAttribute("VehicleImage", image)
		model:SetAttribute("PreviewYawOffset", offset)
		model.Parent = viewports

		local item = Instance.new("Folder")
		item.Name = name
		item.Parent = data

		item:SetAttribute("DisplayName", name)
		item:SetAttribute("VehicleId", index)
		item:SetAttribute("VehicleCategory", category)
		item:SetAttribute("VehicleImage", image)
		item:SetAttribute("PreviewYawOffset", offset)
		item:SetAttribute("SearchText", clean(name .. " " .. tostring(index) .. " " .. category))
	end
end

collisions()
loadcategories()

local spawnremote = ensure("RemoteFunction", "SpawnCar")
local deleteremote = ensure("RemoteEvent", "DeleteCars")

build()

spawnremote.OnServerInvoke = spawncar
deleteremote.OnServerEvent:Connect(deletecars)
players.PlayerRemoving:Connect(deletecars)

vehicles.ChildAdded:Connect(function()
	task.defer(build)
end)

vehicles.ChildRemoved:Connect(function()
	task.defer(build)
end)