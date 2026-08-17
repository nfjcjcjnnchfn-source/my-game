local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local GROUP_ID = 34674811
local ADMIN_RANK = 151
local OWNER_ID = 8155043955

local FULL_ACCESS_IDS = {
	[10415314234] = true,
}

local GRANT_ALL_TO_ADMINS = true
local ADMIN_GRANT_IN_STUDIO = false
local IS_STUDIO = RunService:IsStudio()
local CHECK_TIMEOUT = 6

local function grantAll(plr_data)
	for _, Data in ClientDataStorage.GamePass do
		plr_data.Gamepasses[Data.Name] = true
	end
end

return function(plr: Player, plr_data)
	if not plr_data or not plr_data.Gamepasses then
		return
	end

	if FULL_ACCESS_IDS[plr.UserId] then
		grantAll(plr_data)
		return
	end

	local isAdmin = false
	if GRANT_ALL_TO_ADMINS and not (IS_STUDIO and not ADMIN_GRANT_IN_STUDIO) then
		if plr.UserId == OWNER_ID then
			isAdmin = true
		else
			local ok, rank = pcall(function()
				return plr:GetRankInGroupAsync(GROUP_ID)
			end)
			if ok and type(rank) == "number" and rank >= ADMIN_RANK then
				isAdmin = true
			end
		end
	end

	if isAdmin then
		grantAll(plr_data)
		return
	end

	local pending = 0

	for _, Data in ClientDataStorage.GamePass do
		if not plr_data.Gamepasses[Data.Name] and Data.Id then
			pending += 1
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, Data.Id)
				end)
				if ok and owns and plr_data.Gamepasses then
					plr_data.Gamepasses[Data.Name] = true
				end
				pending -= 1
			end)
		end
	end

	local deadline = os.clock() + CHECK_TIMEOUT
	while pending > 0 and os.clock() < deadline do
		task.wait(0.05)
	end
end