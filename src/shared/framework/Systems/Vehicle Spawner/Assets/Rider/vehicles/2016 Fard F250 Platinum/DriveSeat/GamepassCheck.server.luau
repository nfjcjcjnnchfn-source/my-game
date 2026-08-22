local seat = script.Parent
local gamepassId = 1350929395 -- Put your gamepass ID here

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local function hasGamepass(player)
	local success, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamepassId)
	end)
	if success then
		return result
	else
		return false
	end
end

local function checkOccupant()
	local humanoid = seat.Occupant
	if humanoid then
		local player = Players:GetPlayerFromCharacter(humanoid.Parent)
		if player and not hasGamepass(player) then
			humanoid.Sit = false
			seat:Sit(nil)
		end
	end
end

seat:GetPropertyChangedSignal("Occupant"):Connect(checkOccupant)

while true do
	checkOccupant()
	task.wait(0.5)
end

-- Made by SoyCetrex