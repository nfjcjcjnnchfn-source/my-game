local player = game.Players.LocalPlayer
local UIS = game:GetService("UserInputService")
local normalSpeed = 8
local sprintSpeed = 20
local speedIncrement = 0.5
local sprinting = false
local sprintEnabled = true -- 🔑 disabled when in VehicleSeat

-- Mobile button reference
local playerGui = player:WaitForChild("PlayerGui")
local mobileGui = playerGui:WaitForChild("MobileSprint")
local sprintButton = mobileGui:WaitForChild("SprintButton")

-- Initial mobile visibility
mobileGui.Enabled = UIS.TouchEnabled

local function updateMobileGui()
	if UIS.TouchEnabled and sprintEnabled then
		mobileGui.Enabled = true
	else
		mobileGui.Enabled = false
	end
end

local function setupCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.WalkSpeed = normalSpeed

	-- 🔒 Seat detection
	humanoid.Seated:Connect(function(isSeated, seat)
		if isSeated and seat and seat:IsA("VehicleSeat") then
			sprintEnabled = false
			sprinting = false
			humanoid.WalkSpeed = normalSpeed
		else
			sprintEnabled = true
		end
		updateMobileGui()
	end)

	-- Sprint logic loop
	task.spawn(function()
		while humanoid.Parent do
			if sprintEnabled then
				if sprinting then
					if humanoid.WalkSpeed < sprintSpeed then
						humanoid.WalkSpeed = math.min(humanoid.WalkSpeed + speedIncrement, sprintSpeed)
					end
				else
					if humanoid.WalkSpeed > normalSpeed then
						humanoid.WalkSpeed = math.max(humanoid.WalkSpeed - speedIncrement, normalSpeed)
					end
				end
			end
			task.wait(0.03)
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
sprintButton.MouseButton1Click:Connect(function()
	toggleSprint()
end)