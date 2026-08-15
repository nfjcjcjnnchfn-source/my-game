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

local function Suffix(n: number): string
	if n == 1 then return "1St" end
	if n == 2 then return "2Nd" end
	if n == 3 then return "3Rd" end
	return n .. "Th"
end

return function(Plr: Player)
	local applied = false
	local next_reborn = 0
	local next_reborn_data = nil
	local new_item = 1
	local fast_runner = false





	DataManager:UpdatePlayerData(Plr, function(dt)
		next_reborn = dt.Stats.Reborns + 1
		next_reborn_data = ClientDataStorage.Reborns[next_reborn]


		if not next_reborn_data then return end
		if dt.Equipments.CurrentStage < next_reborn_data.Stage then return end
		if dt.Stats.Coins < next_reborn_data.Price then return end

		local ResetsToStage = next_reborn_data.ResetsToStage or 0

		dt.Stats.Reborns += 1
		dt.Stats.RebornPoints += next_reborn_data.PointsGiven
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Stage = ResetsToStage
		dt.leaderstats.Muscle = 0

		if dt.Gamepasses["InfiniteSize"] then
			dt.Equipments.CurrentItem = 11
			dt.Equipments.ItemsOwned = {1, 11}
			dt.Equipments.CurrentDna = "Apophis"
			dt.Equipments.OwnedDnas = {1, 8, "Apophis"}
		elseif dt.Gamepasses["VIP"] then
			dt.Equipments.CurrentItem = 11
			dt.Equipments.ItemsOwned = {1, 11}
			dt.Equipments.CurrentDna = 8
			dt.Equipments.OwnedDnas = {1, 8}
		else
			dt.Equipments.CurrentItem = 1
			dt.Equipments.ItemsOwned = {1}
			dt.Equipments.CurrentDna = 1
			dt.Equipments.OwnedDnas = {1}
		end

		dt.Equipments.CurrentStage = ResetsToStage
		dt.Equipments.BestStage = ResetsToStage

		new_item = dt.Equipments.CurrentItem
		fast_runner = dt.Gamepasses["FastRunner"] == true
		applied = true
	end)

	if not applied then
		return false
	end


	pcall(function() RemoveFunc(Plr) end)
	pcall(function() EquipFunc(Plr, new_item) end)
	pcall(function() ResizePlr(Plr, 0) end)

	if Plr.Character then
		local humanoid = Plr.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = fast_runner and 32 or 16
		end
	end

	RemoteEvent:FireClient(Plr, "UpdateBar", "Coins", 0)
	RemoteEvent:FireClient(Plr, "UpdateBar", "Muscle", 0)
	BackEvent:FireClient(Plr)

	ChatEvent:FireAllClients(
		string.format("%s HAS BOUGHT %s REBORN!", Plr.Name, Suffix(next_reborn)),
		{ r = 170, g = 85, b = 255 }
	)

	if Plr.Character then
		pcall(function() PlayEffect(Plr.Character, next_reborn) end)
	end



	if next_reborn_data.BadgeId then
		task.spawn(function()
			pcall(function()
				if not BadgeService:UserHasBadgeAsync(Plr.UserId, next_reborn_data.BadgeId) then
					BadgeService:AwardBadgeAsync(Plr.UserId, next_reborn_data.BadgeId)
				end
			end)
		end)
	end

	return true
end