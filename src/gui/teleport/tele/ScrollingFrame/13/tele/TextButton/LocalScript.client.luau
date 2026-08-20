wait(1)
local player = game.Players.LocalPlayer
local button = script.Parent
local debounce = false

-- Define the teleport position here
local teleportPosition = Vector3.new(-2502.068, 196.801, -1149.698) -- Change to your desired position

function teleport()
	if not debounce then
		debounce = true
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			-- Teleport the character to the desired position
			character.HumanoidRootPart.CFrame = CFrame.new(teleportPosition)
		else
			warn("Character or HumanoidRootPart not found!")
		end
		-- Reset debounce after a delay
		task.delay(1, function() debounce = false end)
	end
end

button.MouseButton1Click:Connect(teleport)
