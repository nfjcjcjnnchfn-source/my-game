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

return function (Plr: Player)
	local result = false
	DataManager:UpdatePlayerData(Plr, function(dt)
		local next_super_reborn = dt.Stats.SuperRebirths + 1
		local sr_data = ClientDataStorage.SuperRebirths[next_super_reborn]
		if not sr_data then
			return
		end
		if dt.Equipments.CurrentStage < sr_data.Stage then
			return
		end
		if dt.Stats.Coins < sr_data.Price then
			return
		end
		-- Success: apply Super Rebirth
		dt.Stats.SuperRebirths += 1
		-- Reset coins, muscle, stage, and regular rebirths
		dt.Stats.Coins = 0
		dt.Stats.CurrentMuscle = 0
		dt.Stats.Reborns = 0
		dt.leaderstats.Stage = 0
		dt.leaderstats.Muscle = 0
		-- Reset equipment based on VIP status
		if dt.Gamepasses["VIP"] then
			dt.Equipments.CurrentItem = 11
			dt.Equipments.CurrentStage = 0
			dt.Equipments.BestStage = 0
			dt.Equipments.ItemsOwned = {1, 11}
			dt.Equipments.CurrentDna = 8
			dt.Equipments.OwnedDnas = {1, 8}
		else
			dt.Equipments.CurrentItem = 1
			dt.Equipments.CurrentStage = 0
			dt.Equipments.BestStage = 0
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
		local sr_txt = next_super_reborn == 1 and "1ST" or next_super_reborn == 2 and "2ND" or next_super_reborn == 3 and "3RD" or next_super_reborn .. "TH"
		local txt = string.format("%s HAS BOUGHT %s SUPER REBIRTH!", Plr.Name, sr_txt)
		ChatEvent:FireAllClients(txt, {r = 255, g = 215, b = 0})
		result = true
	end)
	return result
end