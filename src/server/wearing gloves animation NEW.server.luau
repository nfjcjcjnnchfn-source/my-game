local Players = game:GetService("Players")

local ANIMATION_ID = "rbxassetid://82765252539815"
local FADE_IN_TIME = 0.3
local FADE_OUT_TIME = 0.1
local ANIMATION_DURATION = 6
local DISABLE_MOVEMENT_TIME = 4.5

local function hasBodyFrontAttachment(accessory)
	if not accessory:IsA("Accessory") then return false end
	local handle = accessory:FindFirstChild("Handle")
	return handle and handle:FindFirstChild("BodyFrontAttachment") ~= nil
end

local function createMovementManager(humanoid)
	local movementBlockVersion = 0

	local function disableMovement(duration)
		movementBlockVersion += 1
		local currentVersion = movementBlockVersion

		humanoid.WalkSpeed = 0
		humanoid.JumpHeight = 0

		task.delay(duration, function()
			if movementBlockVersion == currentVersion then
				humanoid.WalkSpeed = 16
				humanoid.JumpHeight = 0.896
			end
		end)
	end

	return disableMovement
end

local function createAnimationManager()
	local isAnimating = false

	local function scaleR15Hands(character)
		local leftHand = character:FindFirstChild("LeftHand")
		local rightHand = character:FindFirstChild("RightHand")

		if leftHand and leftHand:IsA("MeshPart") then
			leftHand.Size = Vector3.new(0.512, 0.864, 0.546)
		end
		if rightHand and rightHand:IsA("MeshPart") then
			rightHand.Size = Vector3.new(0.512, 0.864, 0.546)
		end
	end

	local function playAnimation(humanoid)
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

		scaleR15Hands(humanoid.Parent)

		task.delay(ANIMATION_DURATION, function()
			if track.IsPlaying then
				track:Stop(FADE_OUT_TIME)
			end
		end)

		track.Stopped:Connect(function()
			isAnimating = false
		end)
	end

	return playAnimation
end

local function onAccessoryAdded(character, accessory, disableMovementFunc, playAnimationFunc, initializing)
	if initializing then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if hasBodyFrontAttachment(accessory) then
		playAnimationFunc(humanoid)
		disableMovementFunc(DISABLE_MOVEMENT_TIME)
	end
end

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then return end

	local disableMovementFunc = createMovementManager(humanoid)
	local playAnimationFunc = createAnimationManager()

	local initializing = true
	task.delay(1, function()
		initializing = false
	end)

	character.ChildAdded:Connect(function(child)
		onAccessoryAdded(character, child, disableMovementFunc, playAnimationFunc, initializing)
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end)
