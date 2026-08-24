local Player = game:GetService("Players").LocalPlayer
local Character = Player.Character
local Humanoid = Character:FindFirstChild("Humanoid")
local Mouse = Player:GetMouse()
local RagdollRemote = Player:WaitForChild("RagdollRemote")
local Enabled = true
Input = (game:FindService("ContextActionService") or game:GetService("ContextActionService"))

local Ragdolled = false

Humanoid.StateChanged:Connect(function(old, new)
	if new == Enum.HumanoidStateType.Physics or new == Enum.HumanoidStateType.FallingDown then
		Ragdolled = (new == Enum.HumanoidStateType.Physics)
		RagdollRemote:FireServer(false, true)
	elseif (old == Enum.HumanoidStateType.Physics or old == Enum.HumanoidStateType.FallingDown) and (new ~= Enum.HumanoidStateType.Physics and new ~= Enum.HumanoidStateType.FallingDown) then
		Ragdolled = false
		RagdollRemote:FireServer(false, false)
	end
end)

game["Run Service"].RenderStepped:Connect(function()
	if not Ragdolled then return end
	if Humanoid:GetState() == Enum.HumanoidStateType.Physics then 
		local AnimationTracks = Humanoid:GetPlayingAnimationTracks()

		-- Stop all playing animations
		for i, track in pairs (AnimationTracks) do
			track:Stop()
		end
	else
		Ragdolled = false
	end
end)