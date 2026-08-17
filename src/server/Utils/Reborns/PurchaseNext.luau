local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")
local PlayersService = game:GetService("Players")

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

local Purchasing = {};

PlayersService.PlayerRemoving:Connect(function(plr)
	Purchasing[plr.UserId] = nil
end)

local function Suffix(n: number): string
	if n == 1 then return "1St" end
	if n == 2 then return "2Nd" end
	if n == 3 then return "3Rd" end
	return n .. "Th"
end

return function(Plr: Player)
	if Purchasing[Plr.UserId] then
		return false
	end
	Purchasing[Plr.UserId] = true

	local applied = false
	local next_reborn = 0
	local next_reborn_data = nil
	local new_item = 1
	local fast_runner = false

	DataManager:UpdatePlayerData(Plr, function(dt)
		local current_reborn = dt.Stats.Reborns
		next_reborn = current_reborn + 1
		next_reborn_data = ClientDataStorage.Reborns[next_reborn]

		if not next_reborn_data then return end
		if dt.Equipments.CurrentStage < next_reborn_data.Stage then return end
		if dt.Stats.Coins < next_reborn_data.Price then return end

		local ResetsToStage = next_reborn_data.ResetsToStage or 0

		dt.Stats.Reborns = current_reborn + 1
		dt.Stats.RebornPoints += next_reborn_data.PointsGiven
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.leaderstats.Stage = ResetsToStage
		dt.leaderstats.Muscle = 0

		local eq = dt.Equipments
		if type(eq.ItemsOwned) ~= "table" then eq.ItemsOwned = {1} end
		if type(eq.OwnedDnas) ~= "table" then eq.OwnedDnas = {1} end
		if not table.find(eq.ItemsOwned, 1) then table.insert(eq.ItemsOwned, 1) end
		if not table.find(eq.OwnedDnas, 1) then table.insert(eq.OwnedDnas, 1) end

		if dt.Gamepasses["VIP"] then
			for id, itm in ClientDataStorage.Income_Item do
				if itm.VipItem and not table.find(eq.ItemsOwned, id) then table.insert(eq.ItemsOwned, id) end
			end
			for id, dna in ClientDataStorage.Bag_Item do
				if dna.VipItem and not table.find(eq.OwnedDnas, id) then table.insert(eq.OwnedDnas, id) end
			end
		end
		if dt.Gamepasses["InfiniteSize"] then
			for id, dna in ClientDataStorage.Bag_Item do
				if dna.GamePassItem and dna.GamePassKey == "InfiniteSize" then
					local store_id = id == #ClientDataStorage.Bag_Item and "Apophis" or id
					if not table.find(eq.OwnedDnas, store_id) then table.insert(eq.OwnedDnas, store_id) end
				end
			end
		end

		if not eq.CurrentItem or not table.find(eq.ItemsOwned, eq.CurrentItem) then
			eq.CurrentItem = 1
		end

		local dna_ok = false
		if eq.CurrentDna == "Apophis" then
			dna_ok = dt.Gamepasses["InfiniteSize"] == true
		elseif eq.CurrentDna ~= nil then
			dna_ok = table.find(eq.OwnedDnas, eq.CurrentDna) ~= nil
		end
		if not dna_ok then
			eq.CurrentDna = 1
		end

		eq.CurrentStage = ResetsToStage
		eq.BestStage = ResetsToStage

		new_item = eq.CurrentItem
		fast_runner = dt.Gamepasses["FastRunner"] == true
		applied = true
	end, { allowDecrease = true })

	if not applied then
		Purchasing[Plr.UserId] = nil
		return false
	end

	DataManager:ForceSave(Plr)
	Purchasing[Plr.UserId] = nil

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

	if next_reborn_data and next_reborn_data.BadgeId then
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