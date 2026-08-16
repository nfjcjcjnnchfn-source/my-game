local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

local RemoveWeight = require("../Tools/RemoveWeight")
local GiveAndLoadTool = require("../GiveAndLoadTool")
local ResizePlr = require("../ResizePlr")
local PlayPurchaseEffect = require("./PlayPurchaseEffect")

return function(plr: Player, stageId: number)
	if type(stageId) ~= "number" or stageId % 1 ~= 0 or stageId < 0 then
		return false
	end

	local purchased = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local equipments = dt.Equipments
		local rebornData = ClientDataStorage.Reborns[dt.Stats.Reborns]
		local rebornStage = rebornData and rebornData.Stage or 0

		if equipments.BestStage + 1 < stageId and rebornStage + 1 < stageId then
			return
		end

		local nextStageData = ClientDataStorage.Stage_Item[stageId + 1]
		if not nextStageData then
			return
		end

		local price = nextStageData.Price
		if type(price) ~= "number" or dt.Stats.Coins < price then
			return
		end

		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Muscle = 0

		if stageId > equipments.BestStage then
			equipments.BestStage = stageId
		end

		equipments.CurrentItem = 1
		equipments.ItemsOwned = { 1 }

		RemoteEvent:FireClient(plr, "UpdateLocalData", dt)
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
		RemoteEvent:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)

		RemoveWeight(plr)
		GiveAndLoadTool(plr, 1)
		PlayPurchaseEffect(plr, stageId)
		ResizePlr(plr, 0)

		purchased = true
	end)

	if purchased then
		local badgeId = ClientDataStorage.BadgeID["Stage" .. stageId]
		if badgeId then
			local ok, hasBadge = pcall(function()
				return BadgeService:UserHasBadgeAsync(plr.UserId, badgeId)
			end)
			if ok and not hasBadge then
				pcall(function()
					BadgeService:AwardBadgeAsync(plr.UserId, badgeId)
				end)
			end
		end
	end

	return purchased
end