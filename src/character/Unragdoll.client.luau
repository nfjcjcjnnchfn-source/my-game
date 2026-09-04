-- UnragdollScript (place this in an appropriate location)

local C = game.Players.LocalPlayer.Character
local delayInSeconds = 4 -- Adjust as needed

-- Listen for the custom falling ragdoll event
local fallingRagdollEvent = game.ReplicatedStorage.Events.FallingRagdollEvent

-- Function to unragdoll the character
local function unragdollCharacter()
	if C.Humanoid:GetState() == Enum.HumanoidStateType.Physics then
		C.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) -- Unragdoll
	end
end

-- When the falling ragdoll event fires
fallingRagdollEvent.Event:Connect(function()
	-- Enable ragdoll mode
	C.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	-- Wait for the specified delay
	wait(delayInSeconds)

	-- Unragdoll the character
	unragdollCharacter()
end)
