wait(0.5)
local PhysicsService = game:GetService("PhysicsService")

-- Ensure collision groups exist
PhysicsService:CreateCollisionGroup("RaceCars")
PhysicsService:CreateCollisionGroup("Wheels")

-- Make RaceCars not collide with Wheels
PhysicsService:CollisionGroupSetCollidable("RaceCars", "Wheels", false)

local sdModel = script.Parent:FindFirstChild("sd")

local function setCollisionGroupRecursive(object)
	-- If this object is the "sd" model (or any descendant of it), skip entirely
	if sdModel and (object == sdModel or object:IsDescendantOf(sdModel)) then
		return
	end

	-- Apply collision group to parts
	if object:IsA("BasePart") then
		-- You can adjust this condition to better match your wheel parts
		-- Example: name contains "Wheel", or in a folder called "Wheels", etc.
		if object.Name:lower():find("wheel") then
			PhysicsService:SetPartCollisionGroup(object, "Wheels")
		else
			PhysicsService:SetPartCollisionGroup(object, "RaceCars")
		end
	end

	-- Recurse into children
	for _, child in ipairs(object:GetChildren()) do
		setCollisionGroupRecursive(child)
	end
end

setCollisionGroupRecursive(script.Parent)