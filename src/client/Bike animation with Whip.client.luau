local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer


local L3_LOWER_THRESHOLD = -0.5 
local STICK_DEADZONE = 0.15
local STICK_VERTICAL_BIAS = 1.5
local fadeTime = 0.3
local airFadeTime = 0.15
local startMoveFadeTime = 0.3
local zoneFadeTime = 0.2 -- fade time for whoops/rollers/roughness transitions
local AIR_HOLD_TIME = 0.2
local AIR_FORCE_TIME = 2
local LAND_HOLD_TIME = 0.2 -- how long the land anim plays before resuming ground anims
local BIKE_TAG = "SpawnerBike"
local REQUIRE_SPAWNER_BIKE = false

local ANIMS = {
	Mount         = "rbxassetid://92586616092350",
	Idle          = "rbxassetid://128325003537947",
	Forward       = "rbxassetid://121479475204843",
	Backward      = "rbxassetid://111158082490557",
	Left          = "rbxassetid://92392057408751",
	Right         = "rbxassetid://140013865927122",
	Air           = "rbxassetid://84399749626476",
	LeftControl   = "rbxassetid://107997714416089",
	TurnLeftIdle  = "rbxassetid://114686734308308",
	TurnRightIdle = "rbxassetid://136440701592996",
	StartMoving   = "rbxassetid://74951129185380",
	AirRight      = "rbxassetid://91930325084194",
	AirLeft       = "rbxassetid://76769743258447",
	Land          = "rbxassetid://103139664888800", -- replace with your landing anim ID

	-- new: terrain / zone animations. Replace these with your real animation IDs.
	Whoops        = "rbxassetid://75113503877464", -- put your Whoops anim id here
	Rollers       = "rbxassetid://106459178507766", -- put your Rollers anim id here
	Roughness     = "rbxassetid://0", -- put your Roughness anim id here
}

local POSE_CLIPS = {
	Sit   = "Forward",
	Stand = "Air",
}

-- new: maps a CollectionService tag (put this tag on the ground parts in Studio)
-- to the ANIMS key that should play while the seat is over a part with that tag.
local ZONE_TAGS = {
	Whoops    = "Whoops",
	Rollers   = "Rollers",
	Roughness = "Roughness",
}

local humanoid, animator, activeTrack, currentState
local loadedTracks = {}
local onBike, mounting, leftControlActive, startMovingPlaying, inAir = false, false, false, false, false
local isSitting = true
local airRightTimer, airLeftTimer = 0, 0
local airRightActive, airLeftActive = false, false
local airRightForceTimer, airLeftForceTimer = 0, 0
local isLanding = false

local mobileSteer = 0
local mobileThrottle = 0
local padSteer, padThrottle, padWheelie = 0, 0, false

-- NEW: tracks which zone (if any) we're currently playing, so we don't
-- restart the same looped animation every frame.
local currentZone = nil

local function publishBikeState(sitting, airborne)
	if not humanoid then return end
	if sitting ~= nil then
		humanoid:SetAttribute("bikeSitting", sitting)
	end
	if airborne ~= nil then
		humanoid:SetAttribute("bikeInAir", airborne)
	end
end


local function playAnim(state, looped, fade, absolute)
	local track = loadedTracks[POSE_CLIPS[state] or state]
	if not track then return end

	local priority = absolute and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement

	if activeTrack == track and track.IsPlaying then
		track.Priority = priority
		track.Looped = looped or false
		currentState = state
		return
	end

	if activeTrack and activeTrack.IsPlaying then 
		activeTrack:Stop(fade or fadeTime) 
	end

	track.Priority = priority
	track.Looped = looped or false
	track:Play(fade or fadeTime)
	activeTrack, currentState = track, state
end

local function setupCharacter(char)
	humanoid = char:WaitForChild("Humanoid")
	animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	for _, t in pairs(loadedTracks) do t:Stop(0) end
	loadedTracks = {}
	for name, id in pairs(ANIMS) do
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		loadedTracks[name] = animator:LoadAnimation(anim)
	end
	activeTrack, currentState = nil, nil
	publishBikeState(true, false)
end


local function resetAll()
	for _, t in pairs(loadedTracks) do 
		t:Stop(0.1) 
	end
	activeTrack, currentState = nil, nil
	onBike, mounting, leftControlActive, startMovingPlaying, inAir = false, false, false, false, false
	isSitting = true
	airRightActive, airLeftActive = false, false
	airRightTimer, airLeftTimer = 0, 0
	isLanding = false
	mobileSteer, mobileThrottle = 0, 0
	padSteer, padThrottle, padWheelie = 0, 0, false
	currentZone = nil
	publishBikeState(true, false)
end

local function toggleSit()
	if not onBike or mounting then return end
	isSitting = not isSitting
	startMovingPlaying = false
	publishBikeState(isSitting, nil)
end

local function isSpawnerBike(seat)
	local bike = seat.Parent
	if not bike or not bike:IsA("Model") then return not REQUIRE_SPAWNER_BIKE end
	if CollectionService:HasTag(bike, BIKE_TAG) then return true end
	if bike:GetAttribute("CarCategory") ~= nil or bike:GetAttribute("VehicleId") ~= nil then return true end
	return not REQUIRE_SPAWNER_BIKE
end

local function resolveSteer(seat)
	if mobileSteer ~= 0 then return mobileSteer end
	if math.abs(seat.Steer) > 0.05 then return seat.Steer end
	return padSteer
end

local function resolveThrottle(seat)
	if mobileThrottle ~= 0 then return mobileThrottle end
	if math.abs(seat.Throttle) > 0.05 then return seat.Throttle end
	return padThrottle
end

local AIRBORNE_RAY = Vector3.new(0, -7, 0)
local airborneParams = RaycastParams.new()
airborneParams.FilterType = Enum.RaycastFilterType.Exclude
local airborneFilterBike, airborneFilterChar

-- NEW: single raycast used both for the airborne check and for detecting
-- which (if any) tagged terrain zone the seat is currently over.
local function raycastGround(seat)
	local bike = seat.Parent
	local char = player.Character
	if airborneFilterBike ~= bike or airborneFilterChar ~= char then
		airborneFilterBike, airborneFilterChar = bike, char
		airborneParams.FilterDescendantsInstances = {bike, char}
	end
	return Workspace:Raycast(seat.Position, AIRBORNE_RAY, airborneParams)
end

-- NEW: given a raycast result, returns the ANIMS key for the zone tag found
-- on the hit part, or nil if the part isn't tagged (or nothing was hit).
local function getZoneFromHit(result)
	if not result then return nil end
	local hit = result.Instance
	for tag, animName in pairs(ZONE_TAGS) do
		if CollectionService:HasTag(hit, tag) then
			return animName
		end
	end
	return nil
end


local function connectMobileSupport()
	local pGui = player:WaitForChild("PlayerGui")
	local function bind(obj)
		if obj:IsA("ImageButton") or obj:IsA("TextButton") then
			if obj.Name == "FullThrottle" then
				obj.InputBegan:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileThrottle = 1 end end)
				obj.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileThrottle = 0 end end)
			elseif obj.Name == "Right" then
				obj.InputBegan:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileSteer = 1 end end)
				obj.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileSteer = 0 end end)
			elseif obj.Name == "Left" then
				obj.InputBegan:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileSteer = -1 end end)
				obj.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then mobileSteer = 0 end end)
			elseif obj.Name == "Wheelie" then
				obj.InputBegan:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then leftControlActive = true end end)
				obj.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then leftControlActive = false end end)
			elseif obj.Name == "Sit" or obj.Name == "SitStand" or obj.Name == "Stand" then
				obj.InputBegan:Connect(function(io) if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then toggleSit() end end)
			end
		end
	end
	for _, v in ipairs(pGui:GetDescendants()) do bind(v) end
	pGui.DescendantAdded:Connect(bind)
end


-- CHANGED: now takes the ground raycast result so it can check for a zone
-- tag before falling back to the normal Idle/Forward/Turn logic.
local function handleGroundAnimations(seat, groundHit)
	if inAir then
		inAir, airRightActive, airLeftActive = false, false, false
		publishBikeState(nil, false)
	end

	if not isSitting then
		-- NEW: zone anims only apply while standing.
		local zone = getZoneFromHit(groundHit)
		if zone then
			if currentZone ~= zone then
				currentZone = zone
				playAnim(zone, true, zoneFadeTime)
			end
			return
		elseif currentZone then
			-- just left a zone, clear it so Stand resumes cleanly
			currentZone = nil
		end

		playAnim("Stand", true, fadeTime)
		return
	end

	-- sitting: zone anims don't apply here
	if currentZone then
		currentZone = nil
	end

	local speed = seat.AssemblyLinearVelocity.Magnitude
	local steer = resolveSteer(seat)
	local throttle = resolveThrottle(seat)
	local dot = seat.CFrame.LookVector:Dot(seat.AssemblyLinearVelocity)

	if throttle > 0 and speed < 1 then
		if not startMovingPlaying then
			startMovingPlaying = true
			playAnim("StartMoving", false, startMoveFadeTime, true)

			task.delay(1, function()
				startMovingPlaying = false
			end)
		end
		return
	end

	if speed < 1 then
		if steer > 0.05 then
			playAnim("TurnRightIdle", true, fadeTime)
		elseif steer < -0.05 then
			playAnim("TurnLeftIdle", true, fadeTime)
		else
			playAnim("Idle", true, fadeTime)
		end
	else
		-- IMPORTANT: restore steering animations while moving
		if steer > 0.05 then
			playAnim("Right", true, fadeTime)
		elseif steer < -0.05 then
			playAnim("Left", true, fadeTime)
		elseif dot > 0 then
			playAnim("Forward", true, fadeTime)
		else
			playAnim("Backward", true, fadeTime)
		end
	end
end


RunService.RenderStepped:Connect(function(dt)
	if not humanoid then return end

	local seat = humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") or not isSpawnerBike(seat) then
		if onBike then resetAll() end
		return
	end

	if not onBike then
		onBike = true
		mounting = true
		isSitting = true
		publishBikeState(true, false)
		local bike = seat.Parent
		local NoKickstart = bike and bike:GetAttribute("NoKickstart") or false
		if not NoKickstart then
			playAnim("Mount", false, fadeTime)
			task.delay(1, function() if humanoid.SeatPart == seat then mounting = false playAnim("Idle", true, fadeTime) end end)
		else
			mounting = false
			playAnim("Idle", true, fadeTime)
		end
		return
	end

	if (leftControlActive or padWheelie) and not mounting and isSitting then
		if seat.AssemblyLinearVelocity.Magnitude > 2 then
			playAnim("LeftControl", true, fadeTime)
			return
		end
	end

	if mounting then return end

	-- CHANGED: single raycast per frame, reused for both airborne and zone checks.
	local groundHit = raycastGround(seat)

	if groundHit == nil then
		-- entered air
		if not inAir then
			inAir = true
			isLanding = false
			currentZone = nil
			playAnim("Air", true, airFadeTime)
			publishBikeState(nil, true)
		end

		local steer = resolveSteer(seat)
		if not airRightActive and not airLeftActive then
			if steer > 0.05 then
				airRightTimer += dt
				if airRightTimer >= AIR_HOLD_TIME then playAnim("AirRight", false, airFadeTime, true) airRightActive, airRightForceTimer, airRightTimer = true, 0, 0 end
			elseif steer < -0.05 then
				airLeftTimer += dt
				if airLeftTimer >= AIR_HOLD_TIME then playAnim("AirLeft", false, airFadeTime, true) airLeftActive, airLeftForceTimer, airLeftTimer = true, 0, 0 end
			else airRightTimer, airLeftTimer = 0, 0 end
		end
		if airRightActive then
			airRightForceTimer += dt
			if airRightForceTimer >= AIR_FORCE_TIME then airRightActive = false playAnim("Air", true, airFadeTime) end
		elseif airLeftActive then
			airLeftForceTimer += dt
			if airLeftForceTimer >= AIR_FORCE_TIME then airLeftActive = false playAnim("Air", true, airFadeTime) end
		end
	else
		-- just landed
		if inAir and not isLanding then
			inAir = false
			airRightActive, airLeftActive = false, false
			airRightTimer, airLeftTimer = 0, 0
			isLanding = true
			publishBikeState(nil, false)
			playAnim("Land", false, airFadeTime, true)
			task.delay(LAND_HOLD_TIME, function()
				isLanding = false
			end)
			return
		end

		if isLanding then return end

		handleGroundAnimations(seat, groundHit)
	end
end)


ContextActionService:BindAction("bikeSitToggle", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		toggleSit()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.T, Enum.KeyCode.ButtonB)

ContextActionService:BindAction("bikeWheelie", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		leftControlActive = true
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		leftControlActive = false
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.LeftControl)

UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.Thumbstick1 then return end

	local x, y = input.Position.X, input.Position.Y
	padSteer = (math.abs(x) > STICK_DEADZONE) and x or 0
	padThrottle = (math.abs(y) > STICK_DEADZONE and math.abs(y) >= math.abs(x)) and y or 0
	padWheelie = y <= L3_LOWER_THRESHOLD and math.abs(y) > math.abs(x) * STICK_VERTICAL_BIAS
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		padSteer, padThrottle, padWheelie = 0, 0, false
	end
end)

connectMobileSupport()
if player.Character then setupCharacter(player.Character) end
player.CharacterAdded:Connect(setupCharacter)
