-- UnragdollScript (place this in an appropriate location)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local delayInSeconds = 4 -- Adjust as needed

-- Listen for the custom falling ragdoll event
local fallingRagdollEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("FallingRagdollEvent")

-- Function to unragdoll the character
local function unragdollCharacter()
	local C = player.Character
	if not C then return end
	local humanoid = C:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	if humanoid:GetState() == Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) -- Unragdoll
	end
end

-- When the falling ragdoll event fires
fallingRagdollEvent.Event:Connect(function()
	local C = player.Character
	if not C then return end
	local humanoid = C:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	-- Enable ragdoll mode
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	-- Wait for the specified delay
	task.wait(delayInSeconds)

	-- Unragdoll the character
	unragdollCharacter()
end)