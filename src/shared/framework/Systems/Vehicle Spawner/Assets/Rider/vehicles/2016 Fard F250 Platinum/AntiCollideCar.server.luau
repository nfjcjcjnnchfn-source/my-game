wait(0.5)
local PhysicsService = game:GetService("PhysicsService")

local function setCollisionGroupRecursive(object)
	-- ❌ Skip the model named "sd" entirely
	if object:IsA("Model") and object.Name == "sd" then
		return
	end

	-- ✅ Apply collision group to parts
	if object:IsA("BasePart") then
		PhysicsService:SetPartCollisionGroup(object, "RaceCars")
	end

	-- 🔁 Recurse
	for _, child in ipairs(object:GetChildren()) do
		setCollisionGroupRecursive(child)
	end
end

setCollisionGroupRecursive(script.Parent)
