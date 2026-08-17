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

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function PassKey(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

local function DnaOwnKey(data, id)
	if data.GamePassItem then
		return data.Name
	end
	return id
end

local function ResetOwned(dt)
	local eq = dt.Equipments
	local gamepasses = dt.Gamepasses

	local items = { 1 }
	local dnas = { 1 }

	for id, data in ClientDataStorage.Income_Item do
		if IsSpecial(data) then
			local key = PassKey(data)
			if key and gamepasses[key] == true then
				if not table.find(items, id) then
					table.insert(items, id)
				end
			end
		end
	end

	for id, data in ClientDataStorage.Bag_Item do
		if IsSpecial(data) then
			local key = PassKey(data)
			if key and gamepasses[key] == true then
				local ownKey = DnaOwnKey(data, id)
				if not table.find(dnas, ownKey) then
					table.insert(dnas, ownKey)
				end
			end
		end
	end

	eq.ItemsOwned = items
	eq.OwnedDnas = dnas
	eq.CurrentItem = 1
	eq.BestItem = 1
	eq.CurrentDna = 1
	eq.BestDna = 1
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

		ResetOwned(dt)

		local eq = dt.Equipments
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

	local fresh = DataManager:GetPlayerData(Plr)
	if fresh then
		RemoteEvent:FireClient(Plr, "UpdateLocalData", fresh)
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