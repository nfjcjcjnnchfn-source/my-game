local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Game = ServerScriptService:WaitForChild("Game")
local Utils = ServerScriptService:WaitForChild("Utils")
local PlayersModule = Game:WaitForChild("Players")
local BloodlineUtils = Utils:WaitForChild("Bloodline")
local NpcUtils = Utils:WaitForChild("Npc")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local Events = ReplicatedStorage:WaitForChild("Events")

local HiddenStats = require(PlayersModule:WaitForChild("HiddenStats"))
local RefreshCombatStats = require(BloodlineUtils:WaitForChild("RefreshCombatStats"))
local RaceSelect = require(BloodlineUtils:WaitForChild("RaceSelect"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local GodSkill = require(NpcUtils:WaitForChild("GodSkill"))
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

local PopupEvent = Events:WaitForChild("P")

RaceSelect.Init()

local function ResolveKiller(model: Model): Player?
	local killerId = model:GetAttribute("KilledBy")
	if type(killerId) ~= "number" then
		return nil
	end

	local plr = Players:GetPlayerByUserId(killerId)
	if not plr or not plr.Parent then
		return nil
	end

	return plr
end

local function GetPlayerRace(plr: Player): string?
	local race = BloodlineData.GetRace(HiddenStats.Get(plr, "BloodlineRace"))
	if race then
		return race
	end

	return BloodlineData.GetRace(plr:GetAttribute("BloodlineRace"))
end

local function MatchesPath(plr: Player, config, modelName: string?): boolean
	local faction = NpcConfig.ResolveFaction(modelName, config)
	if not faction then
		return true
	end

	local race = GetPlayerRace(plr)
	if not race then
		return true
	end

	return race == faction
end

return function(model: Model, config): boolean
	if not model or not config then
		return false
	end

	local plr = ResolveKiller(model)
	if not plr then
		return false
	end

	if config.IsBoss == true then
		if config.GodSkill == true then
			GodSkill.TryDrop(plr, config.GodSkillName or config.SkillProfile)
		end
		return true
	end

	if not MatchesPath(plr, config, model.Name) then
		return false
	end

	local cost = tonumber(config.BloodlineCost) or 0
	if cost <= 0 then
		return false
	end

	local state = HiddenStats.Consume(plr, cost)
	if not state then
		return false
	end

	if (state.Spent or 0) > 0 then
		PopupEvent:FireClient(plr, BloodlineData.PopupTemplate, state.Spent)
	end

	if state.Advanced then
		RefreshCombatStats(plr)
	end

	return true
end