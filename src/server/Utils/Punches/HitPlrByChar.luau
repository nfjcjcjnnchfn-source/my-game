local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local DATA = ServerScriptService:WaitForChild("Data")
local Services = ServerScriptService:WaitForChild("Services")

local GiveRewards = require(PunchesUtils:WaitForChild("GiveRewards"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))
local DataManager = require(Services:WaitForChild("DataManager"))

return function (plr: Player, CharMdl: Model)
	local PlrDamage = plr:GetAttribute("Damage") or 1
	local PlrChar = plr.Character
	local NextPlayer = Players:GetPlayerFromCharacter(CharMdl)
	if NextPlayer then
		local NextPlrHumanoid = CharMdl:WaitForChild("Humanoid")
		local PlrHumanoid = PlrChar:WaitForChild("Humanoid")
		local killerhpdata = HealthsData[plr.UserId]
		local PlrHpData = HealthsData[NextPlayer.UserId]
		if not PlrHpData then return false end
		if PlrHpData._health > 0 and killerhpdata._health > 0 then
			local KillerData = DataManager:GetPlayerData(plr)
			local VictimData = DataManager:GetPlayerData(NextPlayer)
			if KillerData and VictimData then
				local VictimFame = VictimData.Stats.CurrentFame
				if VictimFame >= 0 then
					if not KillerData.Settings.AtkGood then
						return false
					end
				else
					if not KillerData.Settings.AtkBad then
						return false
					end
				end
			end
			PlrHpData:TakeDamage(PlrDamage)
			if PlrHpData._health <= 0 then
				return GiveRewards(plr, NextPlayer)
			end
			return true
		end
	end
	return false
end