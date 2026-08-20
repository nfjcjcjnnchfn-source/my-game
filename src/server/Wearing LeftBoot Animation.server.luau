local Players = game:GetService("Players")

local ANIMATION_ID = "rbxassetid://131956089053949"
local FADE_IN_TIME = 0.3
local FADE_OUT_TIME = 0.1
local ANIMATION_DURATION = 6
local DISABLE_MOVEMENT_TIME = 5


local function hasAttachment(accessory, attachmentName)
	if not accessory:IsA("Accessory") then return false end
	local handle = accessory:FindFirstChild("Handle")
	if not handle then return false end
	return handle:FindFirstChild(attachmentName) ~= nil
end

local function createMovementManager(humanoid)
	local movementBlockVersion = 0
	local originalSpeed = humanoid.WalkSpeed
	local originalJump = humanoid.JumpHeight

	return function(duration)
		movementBlockVersion += 1
		local currentVersion = movementBlockVersion
		humanoid.WalkSpeed = 0
		humanoid.JumpHeight = 0
		task.delay(duration, function()
			if movementBlockVersion == currentVersion and humanoid and humanoid.Parent then
				humanoid.WalkSpeed = originalSpeed
				humanoid.JumpHeight = originalJump
			end
		end)
	end
end

local function createAnimationManager()
	local isAnimating = false
	local animation = Instance.new("Animation")
	animation.AnimationId = ANIMATION_ID

	return function(humanoid)
		if isAnimating then return end
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
		local track = animator:LoadAnimation(animation)
		isAnimating = true
		track:Play(FADE_IN_TIME)
		task.delay(ANIMATION_DURATION, function()
			if track.IsPlaying then track:Stop(FADE_OUT_TIME) end
		end)
		track.Stopped:Connect(function() 
			isAnimating = false 
			track:Destroy()
		end)
	end
end


local function handleLegEquip(character, newAccessory, side)
	local attachmentName = side .. "FootAttachment"
	local partsToHide = {side .. "LowerLeg", side .. "Foot"}


	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Accessory") and child ~= newAccessory then
			if hasAttachment(child, attachmentName) then
				child:Destroy()
			end
		end
	end


	for _, partName in ipairs(partsToHide) do
		local part = character:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			part.Transparency = 1
		end
	end
end

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	local disableMovementFunc = createMovementManager(humanoid)
	local playAnimationFunc = createAnimationManager()


	local isInitialLoad = true
	task.delay(2, function() isInitialLoad = false end)

	character.ChildAdded:Connect(function(child)
		if isInitialLoad then return end

		task.defer(function()
			if not child:IsA("Accessory") then return end

			local triggerAction = false


			if hasAttachment(child, "RightFootAttachment") then
				handleLegEquip(character, child, "Right")
				triggerAction = true
			end


			if hasAttachment(child, "LeftFootAttachment") then
				handleLegEquip(character, child, "Left")
				triggerAction = true
			end


			if hasAttachment(child, "NeckAttachment") then
				triggerAction = true
			end


			if triggerAction then
				playAnimationFunc(humanoid)
				disableMovementFunc(DISABLE_MOVEMENT_TIME)
			end
		end)
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char) onCharacterAdded(player, char) end)
end)