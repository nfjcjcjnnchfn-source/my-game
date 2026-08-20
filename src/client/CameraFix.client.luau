local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Config
local FP_DISTANCE = 2.4          -- first-person detection threshold
local LERP_ALPHA = 0.18          -- how fast camera offset smooths (0.1–0.3 range usually feels nice)

-- Current smoothing state
local currentOffset = Vector3.new(0, 0, 0)

local connection       -- we'll store the RenderStepped connection here

local function setupCharacter(character)
	if not character then return end

	local head       = character:WaitForChild("Head", 8)
	local upperTorso = character:WaitForChild("UpperTorso", 8)
	local humanoid   = character:WaitForChild("Humanoid", 8)

	if not (head and upperTorso and humanoid) then
		warn("Missing essential character parts")
		return
	end

	-- Clean up previous connection if exists
	if connection then
		connection:Disconnect()
		connection = nil
	end

	connection = RunService.RenderStepped:Connect(function()
		----------------------------------------------------------------
		-- First-person detection (with buffer zone)
		----------------------------------------------------------------
		local dist = (camera.CFrame.Position - head.Position).Magnitude
		local isFirstPerson = dist < FP_DISTANCE

		----------------------------------------------------------------
		-- Smooth camera offset
		----------------------------------------------------------------
		local targetOffset = isFirstPerson and Vector3.new(0, 0, -1.8) or Vector3.new()
		currentOffset = currentOffset:Lerp(targetOffset, LERP_ALPHA)
		humanoid.CameraOffset = currentOffset

		----------------------------------------------------------------
		-- Reset transparency of all BaseParts
		----------------------------------------------------------------
		for _, v in character:GetChildren() do
			if v:IsA("BasePart") then
				v.LocalTransparencyModifier = 0
			end
		end

		----------------------------------------------------------------
		-- Handle accessories (keep gloves visible)
		----------------------------------------------------------------
		for _, acc in character:GetChildren() do
			if acc:IsA("Accessory") then
				local handle = acc:FindFirstChild("Handle")
				if handle then
					local att = handle:FindFirstChildWhichIsA("Attachment")
					local isGlove = false

					if att then
						local name = att.Name
						if name == "RightGripAttachment" or
							name == "LeftGripAttachment" or
							name == "BodyFrontAttachment" then
							isGlove = true
						end
					end

					handle.LocalTransparencyModifier = isFirstPerson and (isGlove and 0 or 1) or 0
				end
			end
		end

		----------------------------------------------------------------
		-- Hide head + upper torso in first person
		----------------------------------------------------------------
		if isFirstPerson then
			if head       then head.LocalTransparencyModifier       = 1 end
		end
	end)
end

-- Initial character
if player.Character then
	setupCharacter(player.Character)
end

-- Respawn / new character
player.CharacterAdded:Connect(setupCharacter)