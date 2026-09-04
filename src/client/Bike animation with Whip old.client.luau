local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer


local L3_LOWER_THRESHOLD = -0.5 
local fadeTime = 0.3
local airFadeTime = 0.15
local startMoveFadeTime = 0.3
local HIGH_SPEED_THRESHOLD = 200 / 3.6
local AIR_HOLD_TIME = 0.2
local AIR_FORCE_TIME = 2

local ANIMS = {
	Mount         = "rbxassetid://92586616092350",
	Idle          = "rbxassetid://128325003537947",
	Forward       = "rbxassetid://121479475204843",
	Backward      = "rbxassetid://111158082490557",
	Left          = "rbxassetid://92392057408751",
	Right         = "rbxassetid://140013865927122",
	Air           = "rbxassetid://135149819618633",
	HighSpeed     = "rbxassetid://115669340153571",
	LeftControl   = "rbxassetid://107997714416089",
	TurnLeftIdle  = "rbxassetid://114686734308308",
	TurnRightIdle = "rbxassetid://136440701592996",
	StartMoving   = "rbxassetid://74951129185380",
	AirRight      = "rbxassetid://91930325084194",
	AirLeft       = "rbxassetid://76769743258447"
}

local IGNORED_COLORS = {
	Color3.fromRGB(0,255,0),
	Color3.fromRGB(152,0,0)
}

local humanoid, animator, activeTrack, currentState
local loadedTracks = {}
local onBike, mounting, leftControlActive, startMovingPlaying, inAir = false, false, false, false, false
local airRightTimer, airLeftTimer = 0, 0
local airRightActive, airLeftActive = false, false
local airRightForceTimer, airLeftForceTimer = 0, 0

local mobileSteer = 0
local mobileThrottle = 0


local function playAnim(state, looped, fade, absolute)
	local track = loadedTracks[state]
	if not track then return end
	if currentState == state and track.IsPlaying then return end

	if activeTrack and activeTrack.IsPlaying then 
		activeTrack:Stop(fade or fadeTime) 
	end

	track.Priority = absolute and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement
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
end


local function resetAll()
	for _, t in pairs(loadedTracks) do 
		t:Stop(0.1) 
	end
	activeTrack, currentState = nil, nil
	onBike, mounting, leftControlActive, startMovingPlaying, inAir = false, false, false, false, false
	airRightActive, airLeftActive = false, false
	airRightTimer, airLeftTimer = 0, 0
	mobileSteer, mobileThrottle = 0, 0
end

local AIRBORNE_RAY = Vector3.new(0, -7, 0)
local airborneParams = RaycastParams.new()
airborneParams.FilterType = Enum.RaycastFilterType.Exclude
local airborneFilterBike, airborneFilterChar

local function isFullyAirborne(seat)
	local bike = seat.Parent
	local char = player.Character
	if airborneFilterBike ~= bike or airborneFilterChar ~= char then
		airborneFilterBike, airborneFilterChar = bike, char
		airborneParams.FilterDescendantsInstances = {bike, char}
	end
	local result = Workspace:Raycast(seat.Position, AIRBORNE_RAY, airborneParams)
	return result == nil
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
			end
		end
	end
	for _, v in ipairs(pGui:GetDescendants()) do bind(v) end
	pGui.DescendantAdded:Connect(bind)
end


local function handleGroundAnimations(seat)
	if inAir then inAir, airRightActive, airLeftActive = false, false, false end
	local speed = seat.AssemblyLinearVelocity.Magnitude
	local steer = (mobileSteer ~= 0) and mobileSteer or seat.Steer
	local throttle = (mobileThrottle ~= 0) and mobileThrottle or seat.Throttle
	local dot = seat.CFrame.LookVector:Dot(seat.AssemblyLinearVelocity)

	if throttle > 0 and speed < 1 then
		if not startMovingPlaying then 
			startMovingPlaying = true 
			playAnim("StartMoving", false, startMoveFadeTime, true) 
			task.delay(1, function() startMovingPlaying = false end)
		end
		return
	end

	if speed < 1 then
		if steer > 0.05 then playAnim("TurnRightIdle", true, fadeTime)
		elseif steer < -0.05 then playAnim("TurnLeftIdle", true, fadeTime)
		else playAnim("Idle", true, fadeTime) end
	else
		if steer > 0.05 then playAnim("Right", true, fadeTime)
		elseif steer < -0.05 then playAnim("Left", true, fadeTime)
		else
			if dot > 0 then
				if speed > HIGH_SPEED_THRESHOLD then playAnim("HighSpeed", true, fadeTime)
				else playAnim("Forward", true, fadeTime) end
			else playAnim("Backward", true, fadeTime) end
		end
	end
end


RunService.RenderStepped:Connect(function(dt)
	if not humanoid then return end

	local seat = humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") then
		if onBike then resetAll() end
		return
	end

	if not onBike then
		onBike = true
		mounting = true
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


	local isL3Down = false
	if UserInputService.GamepadEnabled then
		local gamepads = UserInputService:GetConnectedGamepads()
		if #gamepads > 0 then
			local state = UserInputService:GetGamepadState(gamepads[1])
			for _, input in ipairs(state) do
				-- Verifichiamo il KeyCode corretto per l'analogico sinistro
				if input.KeyCode == Enum.KeyCode.Thumbstick1 then 
					if input.Position.Y <= L3_LOWER_THRESHOLD then
						isL3Down = true
					end
				end
			end
		end
	end

	if (leftControlActive or isL3Down) and not mounting then
		if seat.AssemblyLinearVelocity.Magnitude > 2 then
			playAnim("LeftControl", true, fadeTime)
			return
		end
	end

	if mounting then return end

	if isFullyAirborne(seat) then 
		if not inAir then inAir = true playAnim("Air", true, airFadeTime) end
		local steer = (mobileSteer ~= 0) and mobileSteer or seat.Steer
		if not airRightActive and not airLeftActive then
			if steer > 0.05 then
				airRightTimer += dt
				if airRightTimer >= AIR_HOLD_TIME then playAnim("AirRight", false, airFadeTime, true) airRightActive, airRightForceTimer, airRightTimer = true, 0, 0 end
			elseif steer < -0.05 then
				airLeftTimer += dt
				if airLeftTimer >= AIR_HOLD_TIME then playAnim("AirLeft", false, airFadeTime, true) airLeftActive, airLeftForceTimer, airLeftTimer = true, 0, 0 end
			else airRightTimer, airLeftTimer = 0, 0 end
		end
		if airRightActive then airRightForceTimer += dt if airRightForceTimer >= AIR_FORCE_TIME then airRightActive = false playAnim("Air", true, airFadeTime) end
		elseif airLeftActive then airLeftForceTimer += dt if airLeftForceTimer >= AIR_FORCE_TIME then airLeftActive = false playAnim("Air", true, airFadeTime) end end
	else 
		handleGroundAnimations(seat) 
	end
end)


UserInputService.InputBegan:Connect(function(input, GPE)
	if GPE then return end
	if input.KeyCode == Enum.KeyCode.LeftControl then leftControlActive = true end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftControl then leftControlActive = false end
end)

connectMobileSupport()
if player.Character then setupCharacter(player.Character) end
player.CharacterAdded:Connect(setupCharacter)
