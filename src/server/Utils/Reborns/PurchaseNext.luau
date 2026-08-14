local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Reborns = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Reborns")
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")
local ChatEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Chat")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))
local ResizePlr = require(script.Parent.Parent.ResizePlr)

local BackEvent = Reborns:WaitForChild("Back")

local RemoveFunc = require(script.Parent.Parent.Tools.RemoveWeight)
local EquipFunc = require(script.Parent.Parent.GiveAndLoadTool)
local PlayEffect = require(script.Parent.PlayEffect)

return function (Plr: Player)
	local result = false
	DataManager:UpdatePlayerData(Plr, function(dt)
		local next_reborn = dt.Stats.Reborns + 1
		local next_reborn_data = ClientDataStorage.Reborns[next_reborn]
		if not next_reborn then
			return
		end
		if dt.Equipments.CurrentStage < next_reborn_data.Stage then
			return
		end
		if dt.Stats.Coins < next_reborn_data.Price then
			return
		end
		local ResetsToStage = 0
		if next_reborn_data.ResetsToStage then
			ResetsToStage = next_reborn_data.ResetsToStage
		end
		dt.Stats.Reborns += 1
		dt.Stats.RebornPoints += next_reborn_data.PointsGiven
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Stage = ResetsToStage
		dt.leaderstats.Muscle = 0
		if dt.Gamepasses["VIP"] and not dt.Gamepasses["InfiniteSize"] then
			dt.Equipments.CurrentItem = 11
			dt.Equipments.CurrentStage = ResetsToStage
			dt.Equipments.BestStage = ResetsToStage
			dt.Equipments.ItemsOwned = {1, 11}
			dt.Equipments.CurrentDna = 8
			dt.Equipments.OwnedDnas = {1, 8}
		elseif dt.Gamepasses["InfiniteSize"] then
			dt.Equipments.CurrentItem = 11
			dt.Equipments.CurrentStage = ResetsToStage
			dt.Equipments.BestStage = ResetsToStage
			dt.Equipments.ItemsOwned = {1, 11}
			dt.Equipments.CurrentDna = "Apophis"
			dt.Equipments.OwnedDnas = {1, 8, "Apophis"}
		else
			dt.Equipments.CurrentItem = 1
			dt.Equipments.CurrentStage = ResetsToStage
			dt.Equipments.BestStage = ResetsToStage
			dt.Equipments.ItemsOwned = {1}
			dt.Equipments.CurrentDna = 1
			dt.Equipments.OwnedDnas = {1}
		end
		RemoveFunc(Plr)
		EquipFunc(Plr, dt.Equipments.CurrentItem)
		ResizePlr(Plr, 0) 
		if Plr.Character then
			local walkspeed = 16
			if dt.Gamepasses["FastRunner"] then
				walkspeed *= 2
			end
			Plr.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = walkspeed
		end
		RemoteEvent:FireClient(Plr, "UpdateLocalData", dt)
		RemoteEvent:FireClient(Plr, "UpdateBar", "Coins", 0)
		RemoteEvent:FireClient(Plr, "UpdateBar", "Muscle", 0)
		BackEvent:FireClient(Plr)
		local reborntxt_str = next_reborn == 1 and "1St" or next_reborn == 2 and "2Nd" or next_reborn == 3 and "3Rd" or next_reborn .. "Th"
		local txt = string.format("%s HAS BOUGHT %s REBORN!", Plr.Name, reborntxt_str)
		if next_reborn_data and next_reborn_data["BadgeId"] and not BadgeService:UserHasBadgeAsync(Plr.UserId, next_reborn_data.BadgeId) then
			BadgeService:AwardBadgeAsync(Plr.UserId, next_reborn_data["BadgeId"])
		end
		ChatEvent:FireAllClients(txt, {r = 170, g = 85, b = 255})
		PlayEffect(Plr.Character, next_reborn)
		result = true
	end)
	return result
end