local player = game.Players.LocalPlayer
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local normalSpeed = 8
local sprintSpeed = 20
local speedIncrement = 0.5
local sprinting = false
local sprintEnabled = true -- 🔑 disabled when in VehicleSeat

local accelRate = speedIncrement / 0.03

-- Mobile button reference
local playerGui = player:WaitForChild("PlayerGui")
local mobileGui = playerGui:WaitForChild("MobileSprint", 10)
local sprintButton = mobileGui and mobileGui:WaitForChild("SprintButton", 10)

-- Initial mobile visibility
if mobileGui then
	mobileGui.Enabled = UIS.TouchEnabled
end

local function updateMobileGui()
	if not mobileGui then return end
	if UIS.TouchEnabled and sprintEnabled then
		mobileGui.Enabled = true
	else
		mobileGui.Enabled = false
	end
end

local currentHumanoid = nil
local rampConnection = nil

local function stopRamp()
	if rampConnection then
		rampConnection:Disconnect()
		rampConnection = nil
	end
end

local function startRamp()
	if rampConnection then return end
	rampConnection = RunService.Heartbeat:Connect(function(dt)
		local humanoid = currentHumanoid
		if not humanoid or not humanoid.Parent then
			stopRamp()
			return
		end

		local target = (sprintEnabled and sprinting) and sprintSpeed or normalSpeed
		local current = humanoid.WalkSpeed

		if current < target then
			humanoid.WalkSpeed = math.min(current + accelRate * dt, target)
		elseif current > target then
			humanoid.WalkSpeed = math.max(current - accelRate * dt, target)
		end

		if humanoid.WalkSpeed == target then
			stopRamp()
		end
	end)
end

local function setupCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	currentHumanoid = humanoid
	stopRamp()
	humanoid.WalkSpeed = normalSpeed

	-- 🔒 Seat detection
	humanoid.Seated:Connect(function(isSeated, seat)
		if isSeated and seat and seat:IsA("VehicleSeat") then
			sprintEnabled = false
			sprinting = false
			stopRamp()
			humanoid.WalkSpeed = normalSpeed
		else
			sprintEnabled = true
			startRamp()
		end
		updateMobileGui()
	end)

	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if rampConnection then return end
		local target = (sprintEnabled and sprinting) and sprintSpeed or normalSpeed
		if humanoid.WalkSpeed ~= target then
			humanoid.WalkSpeed = target
		end
	end)
end

-- Character setup
if player.Character then
	setupCharacter(player.Character)
end
player.CharacterAdded:Connect(setupCharacter)

-- Toggle sprint for PC (Shift), Controller (X/Square), and Mobile (tap button)

local function toggleSprint()
	if sprintEnabled then
		sprinting = not sprinting
		startRamp()
	end
end

UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not sprintEnabled then return end

	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.LeftShift then
		toggleSprint()
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
		if input.KeyCode == Enum.KeyCode.ButtonX or input.KeyCode == Enum.KeyCode.ButtonSquare then
			toggleSprint()
		end
	end
end)

-- For mobile: Use MouseButton1Click (works reliably for both mouse and touch tap)
if sprintButton then
	sprintButton.MouseButton1Click:Connect(function()
		toggleSprint()
	end)
end