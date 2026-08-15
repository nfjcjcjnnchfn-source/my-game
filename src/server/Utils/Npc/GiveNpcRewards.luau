local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Game = ServerScriptService:WaitForChild("Game")
local Utils = ServerScriptService:WaitForChild("Utils")
local PlayersModule = Game:WaitForChild("Players")
local BloodlineUtils = Utils:WaitForChild("Bloodline")

local HiddenStats = require(PlayersModule:WaitForChild("HiddenStats"))
local RefreshCombatStats = require(BloodlineUtils:WaitForChild("RefreshCombatStats"))

return function(model: Model, config): boolean
	if not model or not config then
		return false
	end

	if config.IsBoss == true then
		return false
	end

	local cost = tonumber(config.BloodlineCost) or 0
	if cost <= 0 then
		return false
	end

	local killerId = model:GetAttribute("KilledBy")
	if type(killerId) ~= "number" then
		return false
	end

	local plr = Players:GetPlayerByUserId(killerId)
	if not plr or not plr.Parent then
		return false
	end

	local state = HiddenStats.Consume(plr, cost)
	if not state then
		warn("[Bloodline] Failed to consume bloodline for " .. plr.Name)
		return false
	end

	if state.Advanced then
		RefreshCombatStats(plr)
	end

	return true
end