local Players = game:GetService("Players")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")
	camera.CameraSubject = humanoid
	camera.CameraType = Enum.CameraType.Custom
end

player.CharacterAdded:Connect(onCharacterAdded)

if player.Character then
	onCharacterAdded(player.Character)
end
