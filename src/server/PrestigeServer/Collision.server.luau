local players = game:GetService("Players")
local physicsService = game:GetService("PhysicsService")

local groupName = "Players"
if not physicsService:IsCollisionGroupRegistered(groupName) then
	physicsService:RegisterCollisionGroup(groupName)
end

physicsService:CollisionGroupSetCollidable(groupName, groupName, false)

local function setCollisionGroup(character)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = groupName
		end
	end
	character.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = groupName
		end
	end)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(setCollisionGroup)
	if player.Character then
		setCollisionGroup(player.Character)
	end
end

players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(players:GetPlayers()) do
	onPlayerAdded(player)
end
