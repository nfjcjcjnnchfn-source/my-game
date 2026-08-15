local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorage_Mdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")
local RemoveWeightMdl = require("../Tools/RemoveWeight")
local GiveAndLoadToolMdl = require("../GiveAndLoadTool")
local ResizePlr = require("../ResizePlr")
local PlayPurchaseEffect = require("./PlayPurchaseEffect")

return function(plr : Player, stage_id : number)
	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		local CurrentBestStage = dt.Equipments.BestStage
		local current_reborn_data = ClientDataStorage_Mdl.Reborns[dt.Stats.Reborns]
		if CurrentBestStage + 1 < stage_id and current_reborn_data.Stage + 1 < stage_id then
			EquipResult = false
			return
		end
		local NewStageData = ClientDataStorage_Mdl.Stage_Item[stage_id+1]
		if not NewStageData then
			EquipResult = false
			return
		end
		local NewStagePrice = NewStageData.Price
		if dt.Stats.Coins < NewStagePrice then
			EquipResult = false
			return
		end
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Muscle = 0
		dt.Equipments.BestStage = stage_id
		dt.Equipments.CurrentItem = 1
		dt.Equipments.ItemsOwned = {1}
		RemoteEvent:FireClient(plr, "UpdateLocalData", dt)
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
		RemoteEvent:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)
		RemoveWeightMdl(plr)
		GiveAndLoadToolMdl(plr, 1)
		PlayPurchaseEffect(plr, stage_id)
		ResizePlr(plr, 0)
		EquipResult = true
	end)

	if EquipResult then
		local BadgeId = ClientDataStorage_Mdl.BadgeID["Stage" .. stage_id]
		if BadgeId then
			local ok, hasBadge = pcall(function()
				return BadgeService:UserHasBadgeAsync(plr.UserId, BadgeId)
			end)
			if ok and not hasBadge then
				pcall(function()
					BadgeService:AwardBadgeAsync(plr.UserId, BadgeId)
				end)
			end
		end
	end

	return EquipResult
end