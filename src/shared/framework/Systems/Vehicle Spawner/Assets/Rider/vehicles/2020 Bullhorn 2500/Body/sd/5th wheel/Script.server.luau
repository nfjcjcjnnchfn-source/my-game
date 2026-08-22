local door = script.Parent
local prompt = door:WaitForChild("ProximityPrompt")
local isVisible = false

local MarketplaceService = game:GetService("MarketplaceService")
local gamepassId = 1350929395 -- Replace with your actual Gamepass ID

-- Make door invisible and non-collidable on spawn
door.Transparency = 1
door.CanCollide = false

local function toggleRamp()
	isVisible = not isVisible
	door.Transparency = isVisible and 0 or 1
	door.CanCollide = isVisible
end

prompt.Triggered:Connect(function(player)
	local success, hasPass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamepassId)
	end)

	if success and hasPass then
		toggleRamp()
	else
		warn(player.Name .. " tried to use the ramp but doesn't own the Gamepass.")
	end
end)
