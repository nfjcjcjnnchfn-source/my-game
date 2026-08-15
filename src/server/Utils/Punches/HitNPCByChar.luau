local ServerScriptService = game:GetService("ServerScriptService")

local Utils = ServerScriptService:WaitForChild("Utils")
local HpAndDmgUtils = Utils:WaitForChild("HealthAndDamage")
local PunchesUtils = Utils:WaitForChild("Punches")
local NpcUtils = Utils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local MonsterHealthController = require(HpAndDmgUtils:WaitForChild("MonsterHealthController"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))

return function(plr: Player, CharMdl: Model): boolean
	local hpData = MonsterHealthController.Get(CharMdl);
	if not hpData then return false end
	if hpData:IsDead() then return false end
	if CharMdl:GetAttribute("CantDmg") then return false end
	if CharMdl:GetAttribute("unkill") then return false end

	local damage = plr:GetAttribute("Damage") or 0;
	if damage <= 0 then return false end

	local applied = hpData:TakeDamage(damage);
	if not applied then return false end

	CharMdl:SetAttribute("KilledBy", plr.UserId);

	local config = NpcConfig.Get(CharMdl.Name);
	local recoil = config.RecoilDamage or 0;

	local plrHp = HealthsData[plr.UserId];

	if plrHp and recoil > 0 and not plrHp._god_mode and plrHp._health > 0 then
		local maxHealth = plrHp._max_health or 0;

		if config.RecoilDamagePercent and maxHealth > 0 then
			recoil = (maxHealth * config.RecoilDamagePercent) / 100;
		end

		recoil = NpcConfig.Clamp(recoil, config.RecoilMaxPercent, maxHealth);

		if recoil > 0 then
			plrHp:TakeDamage(recoil);

			local char = plr.Character;
			local root = char and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart"));
			if root then
				SpawnDmgEffect(plr, recoil, root.Position, char);
			end
		end
	end

	return true
end