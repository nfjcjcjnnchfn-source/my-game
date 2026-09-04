--[[
		 __________
		/	______/	Car Parts & Tuning
	   /   /_____ _______ _______ _______ ___ __ ___  __ _____
	  /	  ______//		// 		//__  __//  /  //   \/ // ___/
	 /	 /		/	/  //	/  /   / /	/  /  // /\   // ___/
	/___/	   /______//___\__\	  /_/  /_____//_/  \_//____/
	
	https://www.roblox.com/groups/6769995
	
	Vehicle Spawner
	
	@SW_TK
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local PhysicsService = game:GetService("PhysicsService")

local Config = require(ReplicatedStorage:WaitForChild("CarSpawnerConfig")).Server

local vehiclesFolder = ServerStorage:WaitForChild("Vehicles")
local vehicleIds = {}
local playerCars = {}
local categories = {}

-- How hard to launch the player upward before a car is spawned/deleted,
-- and how long to wait for them to clear the ground before continuing.
local JUMP_POWER = Config.PreActionJumpPower or 50
local JUMP_WAIT = Config.PreActionJumpWait or 0.15

-- Collision group setup (replaces dead AntiCollideBike scripts inside bike models)
local function SetupCollisionGroups()
	pcall(function() PhysicsService:RegisterCollisionGroup("RaceCars") end)
	pcall(function() PhysicsService:RegisterCollisionGroup("Bike Grips") end)

	pcall(function() PhysicsService:CollisionGroupSetCollidable("RaceCars", "RaceCars", false) end)
	pcall(function() PhysicsService:CollisionGroupSetCollidable("Bike Grips", "RaceCars", false) end)
	pcall(function() PhysicsService:CollisionGroupSetCollidable("Bike Grips", "Bike Grips", false) end)
end

local function SetCollisionGroupRecursive(object)
	if object:IsA("BasePart") then
		object.CollisionGroup = "RaceCars"
	end
	for _, child in ipairs(object:GetChildren()) do
		SetCollisionGroupRecursive(child)
	end
end

local function ApplyCollisionGroups(model)
	SetCollisionGroupRecursive(model)
	model.DescendantAdded:Connect(function(object)
		if object:IsA("BasePart") then
			object.CollisionGroup = "RaceCars"
		end
	end)
end

local AutoDeleteClasses = {
	["Attachment"]		= true;		-- Attachments error if not parented to basepart
	["PackageLink"]		= true;		-- Cannot change parent of PackageLink
	["WeldConstraint"]	= true;		-- Constraints often cause issues when reparenting
	["Motor6D"]			= true;		-- Motor6D joints should be recreated rather than reparented
	["Bone"]			= true;		-- Bones cannot be reparented between models
	["UIComponents"]	= true;		-- UI elements often have specific parent requirements
}

local function PrepViewportModel(car)
	local displayCar = car:Clone()
	local driveSeat = displayCar:FindFirstChild("DriveSeat")
	local driveSeatCframe = driveSeat and driveSeat.CFrame

	for _, object in ipairs(displayCar:GetDescendants()) do
		local className = object.ClassName

		-- Skip object exceptions
		if table.find(Config.ObjectExceptions, className) then
			continue
		end

		-- Delete unwanted named objects first
		if table.find(Config.AutoDeleteObjects, object.Name) then
			object:Destroy()
			continue
		end

		-- Delete classes that cause viewport issues
		if AutoDeleteClasses[className] then
			object:Destroy()
			continue
		end

		-- Only keep BaseParts that are visible enough
		if object:IsA("BasePart") then
			if object.Transparency > Config.TransparencyLimit then
				object:Destroy()
			else
				object.Anchored = true
			end
		else
			-- Non-BasePart and non-exception → destroy
			object:Destroy()
		end
	end

	-- Recenter model to origin
	local modelCframe = displayCar:GetBoundingBox()
	local pivotCframe = driveSeatCframe or modelCframe
	displayCar:PivotTo(CFrame.new(Vector3.zero) * CFrame.new(-pivotCframe.Position))

	return displayCar
end

-- Forces the player's character to hop upward and briefly waits, so that
-- destroying/spawning a vehicle underneath or around them doesn't launch,
-- clip, or otherwise break their character (especially if they're seated).
local function ForceJumpClear(plr)
	local character = plr.Character
	if character == nil then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end

	-- If they're sitting in a seat (e.g. the vehicle being deleted), eject them first
	if humanoid.Sit then
		humanoid.Sit = false
	end

	local rootPart = character.PrimaryPart or character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		local velocity = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(velocity.X, JUMP_POWER, velocity.Z)
	end

	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end)

	task.wait(JUMP_WAIT)
end

local function SpawnCar(plr, carId)
	if playerCars[plr.UserId] == nil then
		playerCars[plr.UserId] = {}
	end

	local cars = playerCars[plr.UserId]
	if #cars > 0 and os.time() - cars[1].timestamp < Config.SpawnerCooldown then
		return false, "Spawner on cooldown"
	end

	if plr.Character == nil then
		return
	end

	if plr.Character.PrimaryPart == nil then
		return
	end

	local categoryName = vehicleIds[carId]:GetAttribute("CarCategory")
	if categoryName ~= "Default" and categories[categoryName] ~= nil then
		local info = categories[categoryName]

		if info.CanPlayerSpawn(plr) == false then
			if info.ACCESS == "GAMEPASS" and info.PROMPT_GAMEPASS == true then
				MarketplaceService:PromptGamePassPurchase(plr, info.GAMEPASS_ID)
			end
			return false, "Player cannot access vehicle"
		end
	end

	-- Make the player hop clear before anything is destroyed or spawned,
	-- so they can't be crushed/clipped/left stuck mid-seat.
	ForceJumpClear(plr)

	-- Character may have changed (died, reset, etc.) while we waited - re-check.
	if plr.Character == nil or plr.Character.PrimaryPart == nil then
		return
	end

	if #cars >= Config.MaxCarsPerPlayer then
		cars[#cars].car:Destroy()
		cars[#cars] = nil
	end

	local newCar = vehicleIds[carId]:Clone() :: Model
	newCar.PrimaryPart = newCar.DriveSeat		-- im incredibly stupid for not realizing this sooner
	newCar.Parent = workspace

	-- Apply collision groups so bikes don't collide with each other or players
	ApplyCollisionGroups(newCar)

	-- Thanks to @arrivabus415 for the suggestion
	-- TODO: Fix issue where cars spawn sideways when
	-- model orientation isn't set to 0,0,0 while model is flat
	local carCframe = plr.Character.PrimaryPart.CFrame:ToWorldSpace(CFrame.new(0,0,-Config.SpawnerDistance))
	local _, rotY, _ = carCframe:ToOrientation()
	newCar:PivotTo(CFrame.new(carCframe.Position) * CFrame.Angles(0, rotY + math.rad(180), 0))

	local data = {
		car = newCar;
		timestamp = os.time();
	}
	table.insert(cars, 1, data)

	return true, Config.SpawnerCooldown
end

local function DeleteCars(plr)
	if playerCars[plr.UserId] == nil then
		return
	end

	-- Make the player hop clear before their vehicles are destroyed, in case
	-- they're currently seated in one (prevents them being dropped/clipped).
	ForceJumpClear(plr)

	local cars = playerCars[plr.UserId]
	if cars == nil then
		return
	end

	for _, info in pairs(cars) do
		info.car:Destroy()
	end

	playerCars[plr.UserId] = {}
end

local function Init()
	SetupCollisionGroups()

	local displayCarsFolder = Instance.new("Folder")
	displayCarsFolder.Name = "SpawnerViewportModels"

	local spawnRemote = Instance.new("RemoteFunction")
	spawnRemote.Name = "SpawnCar"
	spawnRemote.Parent = ReplicatedStorage

	local deleteRemote = Instance.new("RemoteEvent")
	deleteRemote.Name = "DeleteCars"
	deleteRemote.Parent = ReplicatedStorage

	for _, categoryModule in pairs(ReplicatedStorage:WaitForChild("CarSpawnerCategories"):GetChildren()) do
		if string.sub(categoryModule.Name, 1, 1) == "." then
			continue
		end

		local info = require(categoryModule)
		categories[info.ATTRIBUTE] = info
	end

	for index, car in pairs(vehiclesFolder:GetChildren()) do
		local displayCar = PrepViewportModel(car) :: Model
		displayCar.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		displayCar.Parent = displayCarsFolder

		displayCar:SetAttribute("VehicleId", index)
		vehicleIds[index] = car

		local categoryName = car:GetAttribute("CarCategory")
		print(categoryName)

		if categoryName == nil or categoryName == "" then		-- for some reason the "" condition does not trigger
			car:SetAttribute("CarCategory", "Default")
		else
			if categories[categoryName] == nil then
				warn(
					car.Name .. " with category attribute \"" ..
						categoryName .. "\" does not have category module"
				)
				categories[categoryName] = {
					CanPlayerSpawn = function() return true end
				}
			end
		end
	end

	displayCarsFolder.Parent = ReplicatedStorage

	spawnRemote.OnServerInvoke = SpawnCar
	deleteRemote.OnServerEvent:Connect(DeleteCars)
	game:GetService("Players").PlayerRemoving:Connect(DeleteCars)
end

Init()