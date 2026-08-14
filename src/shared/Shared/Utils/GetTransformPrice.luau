local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataModule = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function(transform_data)
	if transform_data.CustomPrice then
		return transform_data.CustomPrice
	end
	if transform_data.ProductID then
		local ProductData = MarketplaceService:GetProductInfoAsync(transform_data.ProductID, Enum.InfoType.Product)
		if ProductData then
			return ProductData.PriceInRobux .. " R$"
		end
	end
	if transform_data.RebornPointsPrice then
		return transform_data.RebornPointsPrice .. " RP"
	end
	if transform_data.FameRequired then
		return ClientDataModule.AddComas(transform_data.FameRequired) .. " Fame"
	end
	return false
end