local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local FameUtils = Utils:WaitForChild("Fame")
local Events = ReplicatedStorage:WaitForChild("Events")
local P_Rem = Events:WaitForChild("P")

local DataManager = require(Services:WaitForChild("DataManager"))
local GetFameReward = require(FameUtils:WaitForChild("GetFameReward"))
local GetFameText = require(FameUtils:WaitForChild("GetFameTitle"))
local Title = require(Utils:WaitForChild("Title"))

return function (killer: Player, died: Player)
	local SavedDiedFame = 0
	local RecivedFameKiller = 0
	local RecivedFameDied = 0

	DataManager:UpdatePlayerData(died, function(dt)
		dt.leaderstats["Kill Streak"] = 0
		dt.Stats.KillStreak = 0
		SavedDiedFame = dt.Stats.CurrentFame

		local FameReward = GetFameReward(SavedDiedFame)

		if dt.Gamepasses["FameProtection"] then
			FameReward /= 2
		end

		if SavedDiedFame > 0 then
			FameReward = -math.abs(FameReward)
		elseif SavedDiedFame < 0 then
			FameReward = math.abs(FameReward)
		else
			FameReward = 0
		end

		RecivedFameDied = FameReward

		local newFame = dt.Stats.CurrentFame + FameReward

		if (dt.Stats.CurrentFame > 0 and newFame <= 0) or (dt.Stats.CurrentFame < 0 and newFame >= 0) then
			dt.Stats.CurrentFame = 0
		else
			dt.Stats.CurrentFame = newFame
		end

		local CurrentFameTitle = GetFameText(dt.Stats.CurrentFame)
		dt.leaderstats.Fame = CurrentFameTitle
	end)

	DataManager:UpdatePlayerData(killer, function(dt)
		dt.leaderstats["Kill Streak"] += 1
		dt.Stats.TotalKills += 1
		dt.Stats.KillStreak += 1

		local baseReward = GetFameReward(SavedDiedFame)
		local FameReward

		if dt.Gamepasses["DoubleFame"] then
			baseReward *= 2
		end

		if SavedDiedFame < 0 then
			FameReward = math.abs(baseReward)
		else
			FameReward = -math.abs(baseReward)
		end

		RecivedFameKiller = FameReward
		dt.Stats.CurrentFame += FameReward

		local CurrentFameTitle = GetFameText(dt.Stats.CurrentFame)
		dt.leaderstats.Fame = CurrentFameTitle
	end)

	P_Rem:FireClient(killer, "Kill", 1)
	P_Rem:FireClient(killer, (RecivedFameKiller > 0 and "EarnFame" or "LoseFame"), RecivedFameKiller)
	if RecivedFameDied ~= 0 then
		P_Rem:FireClient(died, (RecivedFameDied > 0 and "EarnFame" or "LoseFame"), RecivedFameDied)
	end

	Title:Update(killer, killer.Character)
	Title:Update(died, died.Character)

	return true
end