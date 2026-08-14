local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Colision = {};

function Colision:Init()
	PhysicsService:RegisterCollisionGroup("Player")
	PhysicsService:CollisionGroupSetCollidable("Player", "Player", false)
end

return Colision