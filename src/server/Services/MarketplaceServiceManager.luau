local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local Events = ReplicatedStorage:WaitForChild("Events")
local MarketplaceEvents = Events:WaitForChild("Marketplace")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))
local TransformList = require(Public:WaitForChild("Transformations"))
local BoostsInfo = require(Public:WaitForChild("BoostsInfo"))

local MarketplaceServiceManager = {}
MarketplaceServiceManager.__service = MarketplaceService

local ProcessedPurchases = {}

function MarketplaceServiceManager:ReciveProductInfoById(product_id: string)
	local end_info = {product_data={}}
	local product_is_gamepass = ClientDataStorage_Module.GamePass[product_id]
	local product_is_product = ClientDataStorage_Module.DevProductId[product_id]
	local prduct_is_transform = TransformList[product_id]
	if product_is_gamepass then
		end_info.type = 1
		end_info.product_id = product_is_gamepass.Id
		pcall(function()
			local product_data_result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.GamePass)
			if product_data_result then
				end_info.product_data = product_data_result
			end
		end)
	elseif product_is_product then
		end_info.type = 2
		end_info.product_id = product_is_product
		pcall(function()
			local product_data_result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.Product)
			if product_data_result then
				end_info.product_data = product_data_result
			end
		end)
	elseif prduct_is_transform then
		end_info.type = 2
		end_info.product_id = prduct_is_transform.ProductID
		pcall(function()
			local product_data_result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.Product)
			if product_data_result then
				end_info.product_data = product_data_result
			end
		end)
	end
	return end_info
end

function MarketplaceServiceManager:PurchaseProduct(player: Player, product_type: number, product_id: number)
	if product_type == 1 then
		self.__service:PromptGamePassPurchase(player, product_id)
	elseif product_type == 2 then
		self.__service:PromptProductPurchase(player, product_id)
	elseif product_type == 3 then
		self.__service:PromptPurchase(player, product_id)
	elseif product_type == 4 then
		self.__service:PromptPremiumPurchase(player)
	elseif product_type == 5 then
		self.__service:PromptBulkPurchase(player, product_id)
	elseif product_type == 6 then
		self.__service:PromptSubscriptionPurchase(player, product_id)
	end
end

function MarketplaceServiceManager:AcceptClientRequests()
	MarketplaceEvents:WaitForChild("NativePurchase").OnServerEvent:Connect(function(player: Player, product_id: string)
		if not player:IsDescendantOf(Players) then return end
		local product_info = MarketplaceServiceManager:ReciveProductInfoById(product_id)
		if not product_info then return end
		self:PurchaseProduct(player, product_info.type, product_info.product_id)
	end)
	MarketplaceEvents:WaitForChild("Coin?").OnServerEvent:Connect(function(player: Player, product_id: string)
		if not player:IsDescendantOf(Players) then return end
		local product_info = MarketplaceServiceManager:ReciveProductInfoById(product_id)
		if not product_info then return end
		self:PurchaseProduct(player, product_info.type, product_info.product_id)
	end)
end

function MarketplaceServiceManager:GiveGamepassReward(player: Player, gamePassId: number)
	local GamepassStr = "nil"
	for gpstr, data in ClientDataStorage_Module.GamePass do
		if data.Id == gamePassId then
			GamepassStr = gpstr
		end
	end
	if GamepassStr == "nil" then return end
	DataManager:UpdatePlayerData(player, function(dt)
		dt.Gamepasses[GamepassStr] = true
		MainRemote:FireClient(player, "UpdateLocalData", dt)
	end)
	MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
end

function MarketplaceServiceManager:GiveProductReward(player: Player, productId: number)
	for StrId, BoostData in BoostsInfo do
		
	end
	for StrId, TransData in TransformList do
		if TransData.ProductID == productId then
			DataManager:UpdatePlayerData(player, function (dt)
				table.insert(dt.Equipments.OwnedTransformations, StrId)
				MainRemote:FireClient(player, "UpdateLocalData", dt)
				Events:WaitForChild("Transform"):WaitForChild("Update"):FireClient(player)
			end)
			MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
			return
		end
	end
	for Id, CoinPackData in ClientDataStorage_Module.DevProductId do
		if CoinPackData == productId then
			DataManager:UpdatePlayerData(player, function(dt)
				local coin_pack = tonumber(Id:sub(#Id, #Id))
				if coin_pack then
					local time_mult = ClientDataStorage_Module.TimeMultiplier[coin_pack]
					if time_mult then
						time_mult *= 6
						local CurrentPlrStage = dt.Equipments.CurrentStage
						local CurrentItem = dt.Equipments.CurrentItem
						local ItemData = ClientDataStorage_Module.Income_Item[CurrentItem]
						local StageData = ClientDataStorage_Module.Stage_Item[CurrentPlrStage+1]
						local RebornData = ClientDataStorage_Module.Reborns[dt.Stats.Reborns]
						if ItemData and StageData and RebornData then
							time_mult *= ItemData.MuscleGain
							time_mult *= StageData.Multiplier
							time_mult *= RebornData.CoinBoost
							if dt.Gamepasses["DoubleCoin"] then
								time_mult *= 2
							end
							dt.Stats.Coins += time_mult
							MainRemote:FireClient(player, "UpdateLocalData", dt)
							MainRemote:FireClient(player, "UpdateBar", "Coins", dt.Stats.Coins)
						end
					end
				end
			end)
			MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
			return
		end
	end
end

function MarketplaceServiceManager:ManagePurchases()
	self.__service.PromptGamePassPurchaseFinished:Connect(function(player: Player, gamePassId: number, wasPurchased: boolean)
		if not wasPurchased then return end
		if not self.__service.UserOwnsGamePassAsync(player, gamePassId) then return end
		self:GiveGamepassReward(player, gamePassId)
	end)
end

function MarketplaceServiceManager:Init()
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local purchaseId = receiptInfo.PurchaseId
		if ProcessedPurchases[purchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		ProcessedPurchases[purchaseId] = true
		local productId = receiptInfo.ProductId
		MarketplaceServiceManager:GiveProductReward(player, productId)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	self:AcceptClientRequests()
	self:ManagePurchases()
end

return MarketplaceServiceManager