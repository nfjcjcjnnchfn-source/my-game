local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function(plr: Player,plr_data)
	for GpId, Data in ClientDataStorage.GamePass do
		if MarketplaceService:UserOwnsGamePassAsync(plr.UserId,Data.Id) or plr:GetRankInGroupAsync(34674811) >= 151 or plr.UserId == 8155043955 then
			plr_data.Gamepasses[Data.Name] = true
		end
	end
end