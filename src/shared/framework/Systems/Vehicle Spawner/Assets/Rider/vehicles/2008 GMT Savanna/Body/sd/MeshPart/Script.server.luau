local door = script.Parent
local prompt = door:WaitForChild("ProximityPrompt")
local isVisible = false

-- Make door invisible and non-collidable on spawn
door.Transparency = 1
door.CanCollide = false

local function toggleRamp()
	isVisible = not isVisible
	door.Transparency = isVisible and 0 or 1
	door.CanCollide = isVisible
end

prompt.Triggered:Connect(function(player)
	toggleRamp()
end)
