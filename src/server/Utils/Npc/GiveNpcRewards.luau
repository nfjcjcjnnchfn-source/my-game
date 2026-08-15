local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Game = ServerScriptService:WaitForChild("Game")
local PlayersModule = Game:WaitForChild("Players")
local HiddenStats = require(PlayersModule:WaitForChild("HiddenStats"))


return function(model: Model, config): boolean
	if not model or not config then return false end

	local reward = tonumber(config.BloodlineReward) or 0
	if reward <= 0 then return false end

	local killerId = model:GetAttribute("KilledBy")
	if type(killerId) ~= "number" then return false end

	local plr = Players:GetPlayerByUserId(killerId)
	if not plr or not plr.Parent then return false end

	local total = HiddenStats.Add(plr, "Bloodline", reward)
	if not total then return false end

	return true
end