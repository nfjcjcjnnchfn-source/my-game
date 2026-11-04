local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local playerGroup = "Players"

PhysicsService:RegisterCollisionGroup(playerGroup)
PhysicsService:CollisionGroupSetCollidable(playerGroup, playerGroup, false)

local function applyCollisionGroup(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = playerGroup
		end
	end
	character.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = playerGroup
		end
	end)
end

local function onCharacterAdded(character)
	applyCollisionGroup(character)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)

for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end