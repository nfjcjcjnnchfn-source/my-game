local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local GROUP_NAME = "Players"
PhysicsService:RegisterCollisionGroup(GROUP_NAME)
-- Игроки в этой группе не сталкиваются друг с другом
PhysicsService:CollisionGroupSetCollidable(GROUP_NAME, GROUP_NAME, false)

local function setCollisionGroup(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP_NAME
		end
	end
	character.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = GROUP_NAME
		end
	end)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(setCollisionGroup)
	if player.Character then
		setCollisionGroup(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end