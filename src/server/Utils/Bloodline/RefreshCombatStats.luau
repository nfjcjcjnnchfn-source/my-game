local ServerScriptService = game:GetService("ServerScriptService")

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local DATA = ServerScriptService:WaitForChild("Data")
local HpAndDmgUtils = Utils:WaitForChild("HealthAndDamage")

local DataManager = require(Services:WaitForChild("DataManager"))
local GetMaxHealths = require(HpAndDmgUtils:WaitForChild("GetMaxHealths"))
local GetMaxDamage = require(HpAndDmgUtils:WaitForChild("GetMaxDamage"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))

return function(plr: Player): boolean
	if not plr or not plr.Parent then
		return false
	end

	local data = DataManager:GetPlayerData(plr)
	if not data then
		warn("[Bloodline] No profile data to refresh combat stats for " .. plr.Name)
		return false
	end

	local okHealth, maxHealth = pcall(GetMaxHealths, data)
	if not okHealth or type(maxHealth) ~= "number" or maxHealth <= 0 then
		warn("[Bloodline] Failed to resolve max health for " .. plr.Name)
		return false
	end

	local okDamage, damage = pcall(GetMaxDamage, data)
	if not okDamage or type(damage) ~= "number" then
		warn("[Bloodline] Failed to resolve damage for " .. plr.Name)
		return false
	end

	plr:SetAttribute("MaxHealth", maxHealth)
	plr:SetAttribute("Damage", damage)

	local hp = HealthsData[plr.UserId]
	if hp and type(hp._max_health) == "number" and hp._max_health > 0 then
		local ratio = math.clamp(hp._health / hp._max_health, 0, 1)
		hp._max_health = maxHealth
		hp._health = maxHealth * ratio

		if hp._health > 0 then
			hp._is_dead = false
		end

		hp:Update()
	end

	return true
end