local FADE_IN_TIME = 0.2
local FADE_OUT_TIME = 3
local ANIMATION_ID = "rbxassetid://75959383273856"
local DISABLE_MOVEMENT_TIME = 0

local character = script.Parent
local humanoid = character:WaitForChild("Humanoid")

local movementBlockVersion = 0
local isAnimating = false
local initializing = true

task.delay(1, function()
	initializing = false
end)

local function playPantsAnimation(humanoid)
	if isAnimating then return end
	isAnimating = true

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = ANIMATION_ID

	local track = animator:LoadAnimation(animation)
	track:Play(FADE_IN_TIME)

	task.delay(2, function()
		if track.IsPlaying then
			track:Stop(FADE_OUT_TIME)
		end
	end)

	track.Stopped:Connect(function()
		isAnimating = false
	end)
end

local function disableMovementTemporarily(humanoid, duration)
	movementBlockVersion += 1
	local currentVersion = movementBlockVersion

	local prevWalkSpeed = humanoid.WalkSpeed
	local prevJumpHeight = humanoid.JumpHeight

	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0

	task.delay(duration, function()
		if movementBlockVersion == currentVersion then
			humanoid.WalkSpeed = prevWalkSpeed
			humanoid.JumpHeight = prevJumpHeight
		end
	end)
end

local function handleNewPants(child)
	if initializing then return end
	if child:IsA("Pants") then
		playPantsAnimation(humanoid)
		disableMovementTemporarily(humanoid, DISABLE_MOVEMENT_TIME)
	end
end

local function monitorPants(pantsObj)
	if pantsObj:IsA("Pants") then
		pantsObj:GetPropertyChangedSignal("PantsTemplate"):Connect(function()
			if initializing then return end
			playPantsAnimation(humanoid)
			disableMovementTemporarily(humanoid, DISABLE_MOVEMENT_TIME)
		end)
	end
end

character.ChildAdded:Connect(function(child)
	handleNewPants(child)
	monitorPants(child)
end)

local existingPants = character:FindFirstChildOfClass("Pants")
if existingPants then
	monitorPants(existingPants)
end