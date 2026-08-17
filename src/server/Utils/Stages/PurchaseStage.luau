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

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function BestCoinId(list, best, owned)
	if type(best) ~= "number" or best % 1 ~= 0 or best < 1 then
		best = 1
	end
	local data = list[best]
	if data and not IsSpecial(data) then
		return best
	end
	local fallback = 1
	if type(owned) == "table" then
		for _, entry in ipairs(owned) do
			if type(entry) == "number" then
				local entryData = list[entry]
				if entryData and not IsSpecial(entryData) and entry > fallback then
					fallback = entry
				end
			end
		end
	end
	return fallback
end

local function KeepTool(dt, id)
	if type(id) ~= "number" then
		return false
	end
	local data = ClientDataStorage.Income_Item[id]
	if not IsSpecial(data) then
		return false
	end
	local key = data.GamePassKey or (data.VipItem and "VIP") or nil
	return key ~= nil and dt.Gamepasses[key] == true
end

local function KeepDna(dt, entry)
	if type(entry) == "string" then
		for _, data in ipairs(ClientDataStorage.Bag_Item) do
			if data.Name == entry and IsSpecial(data) then
				local key = data.GamePassKey or (data.VipItem and "VIP") or nil
				return key ~= nil and dt.Gamepasses[key] == true
			end
		end
		return false
	end
	if type(entry) ~= "number" then
		return false
	end
	local data = ClientDataStorage.Bag_Item[entry]
	if not IsSpecial(data) then
		return false
	end
	local key = data.GamePassKey or (data.VipItem and "VIP") or nil
	return key ~= nil and dt.Gamepasses[key] == true
end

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

		if type(equipments.ItemsOwned) ~= "table" then
			equipments.ItemsOwned = { 1 }
		end
		if type(equipments.OwnedDnas) ~= "table" then
			equipments.OwnedDnas = { 1 }
		end

		equipments.BestItem = BestCoinId(ClientDataStorage.Income_Item, equipments.BestItem, equipments.ItemsOwned)
		equipments.BestDna = BestCoinId(ClientDataStorage.Bag_Item, equipments.BestDna, equipments.OwnedDnas)

		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Muscle = 0

		if stageId > equipments.BestStage then
			equipments.BestStage = stageId
		end
		equipments.CurrentStage = stageId
		dt.leaderstats.Stage = stageId

		local keptItems = { 1 }
		for _, id in ipairs(equipments.ItemsOwned) do
			if id ~= 1 and KeepTool(dt, id) and not table.find(keptItems, id) then
				table.insert(keptItems, id)
			end
		end
		equipments.ItemsOwned = keptItems
		equipments.CurrentItem = 1

		local keptDnas = { 1 }
		for _, entry in ipairs(equipments.OwnedDnas) do
			if entry ~= 1 and KeepDna(dt, entry) and not table.find(keptDnas, entry) then
				table.insert(keptDnas, entry)
			end
		end
		equipments.OwnedDnas = keptDnas
		equipments.CurrentDna = 1

		local speed = nextStageData.WalkSpeed
		if dt.Gamepasses["FastRunner"] then
			speed *= 2
		end
		if dt.Settings.Conceal then
			speed = dt.Settings.ConcealSpeed
		end

		local character = plr.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = speed
		end

		RemoveWeight(plr)
		GiveAndLoadTool(plr, 1)
		PlayPurchaseEffect(plr, stageId)
		ResizePlr(plr, 0)

		RemoteEvent:FireClient(plr, "UpdateLocalData", dt)
		RemoteEvent:FireClient(plr, "UpdateBar", "Coins", dt.Stats.Coins)
		RemoteEvent:FireClient(plr, "UpdateBar", "Muscle", dt.Stats.CurrentMuscle)

		purchased = true
	end)

	if purchased then
		local badgeId = ClientDataStorage.BadgeID["Stage" .. stageId]
		if badgeId then
			task.spawn(function()
				local ok, hasBadge = pcall(function()
					return BadgeService:UserHasBadgeAsync(plr.UserId, badgeId)
				end)
				if ok and not hasBadge then
					pcall(function()
						BadgeService:AwardBadgeAsync(plr.UserId, badgeId)
					end)
				end
			end)
		end
	end

	return purchased
end