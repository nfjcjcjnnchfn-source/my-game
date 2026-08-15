local ServerScriptService = game:GetService("ServerScriptService")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local NpcUtils = ServerUtils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local HealthsData = require(DATA:WaitForChild("HealthsData"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))

return function(model: Model, plr: Player, config): boolean
	if not plr or not plr.Parent then return false end

	local hpData = HealthsData[plr.UserId];
	if not hpData then return false end
	if hpData._god_mode then return false end
	if not hpData._health or hpData._health <= 0 then return false end

	local char = plr.Character;
	if not char then return false end

	local hum = char:FindFirstChildOfClass("Humanoid");
	if not hum or hum.Health <= 0 then return false end

	local maxHealth = hpData._max_health or 0;

	local damage = config.AttackDamage or 0;
	if config.AttackDamagePercent and maxHealth > 0 then
		damage = (maxHealth * config.AttackDamagePercent) / 100;
	end

	damage = NpcConfig.Clamp(damage, config.AttackMaxPercent, maxHealth);
	if damage <= 0 then return false end

	hpData:TakeDamage(damage);

	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
	local position = root and root.Position or nil;

	if position then
		SpawnDmgEffect(plr, damage, position, char);
	end

	PlayHitSound(plr, position);

	return true
end