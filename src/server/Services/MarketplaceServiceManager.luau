local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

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









local STUDIO_TEST_PURCHASES = false

local DEBUG = false


local IS_STUDIO = RunService:IsStudio()

local MarketplaceServiceManager = {}
MarketplaceServiceManager.__service = MarketplaceService

local ProcessedPurchases = {}

local function Log(...)
	if DEBUG then
		print("[Marketplace]", ...)
	end
end


local function GamepassNameById(gamePassId: number): string?
	for gpstr, data in ClientDataStorage_Module.GamePass do
		if data.Id == gamePassId then
			return gpstr
		end
	end
	return nil
end

function MarketplaceServiceManager:ReciveProductInfoById(product_id: string)
	local end_info = { product_data = {} }

	local product_is_gamepass = ClientDataStorage_Module.GamePass[product_id]
	local product_is_product = ClientDataStorage_Module.DevProductId[product_id]
	local prduct_is_transform = TransformList[product_id]

	if product_is_gamepass then
		end_info.type = 1
		end_info.product_id = product_is_gamepass.Id
		pcall(function()
			local result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.GamePass)
			if result then
				end_info.product_data = result
			end
		end)
	elseif product_is_product then
		end_info.type = 2
		end_info.product_id = product_is_product
		pcall(function()
			local result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.Product)
			if result then
				end_info.product_data = result
			end
		end)
	elseif prduct_is_transform then
		end_info.type = 2
		end_info.product_id = prduct_is_transform.ProductID
		pcall(function()
			local result = MarketplaceServiceManager.__service:GetProductInfoAsync(end_info.product_id, Enum.InfoType.Product)
			if result then
				end_info.product_data = result
			end
		end)
	end

	return end_info
end

function MarketplaceServiceManager:PurchaseProduct(player: Player, product_type: number, product_id: number)
	if not product_type or not product_id then
		return false
	end


	if IS_STUDIO and STUDIO_TEST_PURCHASES then
		if product_type == 1 then
			Log("Studio test purchase, gamepass", product_id)
			return self:GiveGamepassReward(player, product_id)
		elseif product_type == 2 then
			Log("Studio test purchase, developer product", product_id)
			return self:GiveProductReward(player, product_id)
		end
		return false
	end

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

	return true
end

function MarketplaceServiceManager:AcceptClientRequests()
	local function handle(player: Player, product_id)
		if not player or not player:IsDescendantOf(Players) then return end
		if type(product_id) ~= "string" then return end

		local product_info = MarketplaceServiceManager:ReciveProductInfoById(product_id)
		if not product_info or not product_info.type then
			warn("[Marketplace] Unknown product requested: " .. tostring(product_id))
			return
		end

		self:PurchaseProduct(player, product_info.type, product_info.product_id)
	end

	MarketplaceEvents:WaitForChild("NativePurchase").OnServerEvent:Connect(handle)

	local coinRemote = MarketplaceEvents:FindFirstChild("Coin?")
	if coinRemote then
		coinRemote.OnServerEvent:Connect(handle)
	end
end

function MarketplaceServiceManager:GiveGamepassReward(player: Player, gamePassId: number): boolean
	local GamepassStr = GamepassNameById(gamePassId)
	if not GamepassStr then
		warn("[Marketplace] Gamepass id " .. tostring(gamePassId) .. " is not listed in ClientDataStorage_Module")
		return false
	end

	local granted = false

	local ok = DataManager:UpdatePlayerData(player, function(dt)
		if dt.Gamepasses[GamepassStr] then
			return
		end
		dt.Gamepasses[GamepassStr] = true
		granted = true
	end)

	if not ok then
		warn("[Marketplace] Failed to write gamepass " .. GamepassStr .. " for " .. player.Name)
		return false
	end

	if granted then
		Log("granted gamepass", GamepassStr, "to", player.Name)
		MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
	else
		Log(player.Name, "already owns", GamepassStr)
	end

	return true
end

function MarketplaceServiceManager:GiveProductReward(player: Player, productId: number): boolean

	for StrId, BoostData in BoostsInfo do
		local boostProductId = BoostData.ProductID or BoostData.ProductId
		if boostProductId and boostProductId == productId then
			local ok = DataManager:UpdatePlayerData(player, function(dt)
				dt.Stats.BoostInventory = dt.Stats.BoostInventory or {}
				dt.Stats.BoostInventory[StrId] = (dt.Stats.BoostInventory[StrId] or 0) + 1
			end)
			if ok then
				Log("granted boost", StrId, "to", player.Name)
				MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
			end
			return ok
		end
	end


	for StrId, TransData in TransformList do
		if TransData.ProductID == productId then
			local ok = DataManager:UpdatePlayerData(player, function(dt)
				local owned = false
				for _, name in dt.Equipments.OwnedTransformations do
					if name == StrId then
						owned = true
						break
					end
				end
				if not owned then
					table.insert(dt.Equipments.OwnedTransformations, StrId)
				end
			end)
			if ok then
				Log("granted transformation", StrId, "to", player.Name)
				Events:WaitForChild("Transform"):WaitForChild("Update"):FireClient(player)
				MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
			end
			return ok
		end
	end


	for Id, CoinPackData in ClientDataStorage_Module.DevProductId do
		if CoinPackData == productId then
			local granted = false

			local ok = DataManager:UpdatePlayerData(player, function(dt)
				local coin_pack = tonumber(Id:sub(#Id, #Id))
				if not coin_pack then return end

				local time_mult = ClientDataStorage_Module.TimeMultiplier[coin_pack]
				if not time_mult then return end

				time_mult *= 6

				local ItemData = ClientDataStorage_Module.Income_Item[dt.Equipments.CurrentItem]
				local StageData = ClientDataStorage_Module.Stage_Item[dt.Equipments.CurrentStage + 1]
				if not ItemData or not StageData then return end

				time_mult *= ItemData.MuscleGain
				time_mult *= StageData.Multiplier



				local RebornData = ClientDataStorage_Module.Reborns[dt.Stats.Reborns]
				if RebornData and RebornData.CoinBoost then
					time_mult *= RebornData.CoinBoost
				end

				if dt.Gamepasses["DoubleCoin"] then
					time_mult *= 2
				end

				dt.Stats.Coins += time_mult
				granted = true
				MainRemote:FireClient(player, "UpdateBar", "Coins", dt.Stats.Coins)
			end)

			if ok and granted then
				Log("granted coin pack", Id, "to", player.Name)
				MarketplaceEvents:WaitForChild("ClientMessage"):FireClient(player, "SuccessPurchase")
			end
			return ok and granted
		end
	end

	warn("[Marketplace] Developer product " .. tostring(productId) .. " is not mapped to any reward")
	return false
end

function MarketplaceServiceManager:ManagePurchases()
	self.__service.PromptGamePassPurchaseFinished:Connect(function(player: Player, gamePassId: number, wasPurchased: boolean)
		if not wasPurchased then
			Log(player.Name, "cancelled gamepass purchase", gamePassId)
			return
		end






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




		local success, granted = pcall(function()
			return MarketplaceServiceManager:GiveProductReward(player, receiptInfo.ProductId)
		end)

		if not success or not granted then
			warn("[Marketplace] Failed to grant product " .. tostring(receiptInfo.ProductId) .. ", will retry")
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		ProcessedPurchases[purchaseId] = true
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	self:AcceptClientRequests()
	self:ManagePurchases()
end

return MarketplaceServiceManager