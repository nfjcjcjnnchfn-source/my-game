local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local SuperRebirthsEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("SuperRebirths")
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")
local ChatEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Chat")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local DataManager = require(Services:WaitForChild("DataManager"))
local ResizePlr = require(script.Parent.Parent:WaitForChild("ResizePlr"))

local BackEvent = SuperRebirthsEvents:WaitForChild("Back")

local RemoveFunc = require(script.Parent.Parent.Tools.RemoveWeight)
local EquipFunc = require(script.Parent.Parent.GiveAndLoadTool)

local function Suffix(n: number): string
	if n == 1 then return "1ST" end
	if n == 2 then return "2ND" end
	if n == 3 then return "3RD" end
	return n .. "TH"
end

return function(Plr: Player)
	local applied = false
	local next_super_reborn = 0
	local new_item = 1
	local fast_runner = false

	DataManager:UpdatePlayerData(Plr, function(dt)
		next_super_reborn = dt.Stats.SuperRebirths + 1
		local sr_data = ClientDataStorage.SuperRebirths[next_super_reborn]

		if not sr_data then return end
		if dt.Equipments.CurrentStage < sr_data.Stage then return end
		if dt.Stats.Coins < sr_data.Price then return end

		dt.Stats.SuperRebirths += 1
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.Stats.Reborns = 0
		dt.leaderstats.Stage = 0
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

		dt.Equipments.CurrentStage = 0
		dt.Equipments.BestStage = 0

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
		string.format("%s HAS BOUGHT %s SUPER REBIRTH!", Plr.Name, Suffix(next_super_reborn)),
		{ r = 255, g = 215, b = 0 }
	)

	return true
end