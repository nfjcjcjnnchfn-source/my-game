local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer

local function onCharacterAdded(character)
	local head = character:WaitForChild("Head")
	local nameTag = head:WaitForChild("NameTag")
	nameTag.Enabled = false
end

localPlayer.CharacterAdded:Connect(onCharacterAdded)

-- Handle character that already exists (e.g. respawn)
if localPlayer.Character then
	onCharacterAdded(localPlayer.Character)
end