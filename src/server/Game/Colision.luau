local PhysicsService = game:GetService("PhysicsService")

local Colision = {};

local GROUPS = { "Player", "NPC" };

local function EnsureGroup(name: string)
	local ok, registered = pcall(function()
		return PhysicsService:IsCollisionGroupRegistered(name);
	end)

	if ok and registered then return end

	pcall(function()
		PhysicsService:RegisterCollisionGroup(name);
	end)
end

local function Unlink(a: string, b: string)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(a, b, false);
	end)
end

function Colision:Init()
	for _, name in GROUPS do
		EnsureGroup(name);
	end

	Unlink("Player", "Player");
	Unlink("NPC", "NPC");
	Unlink("NPC", "Player");
end

return Colision