local ServerScriptService = game:GetService("ServerScriptService")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local DATA = ServerScriptService:WaitForChild("Data")

local HealthsData = require(DATA:WaitForChild("HealthsData"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))

return function(model: Model, plr: Player, config): boolean
	local hpData = HealthsData[plr.UserId];
	if not hpData then return false end
	if hpData._god_mode then return false end
	if hpData._health <= 0 then return false end

	local char = plr.Character;
	if not char then return false end

	local hum = char:FindFirstChildOfClass("Humanoid");
	if not hum or hum.Health <= 0 then return false end

	local damage = config.AttackDamage or 0;
	if config.AttackDamagePercent then
		damage = (hpData._max_health * config.AttackDamagePercent) / 100;
	end

	if damage <= 0 then return false end

	hpData:TakeDamage(damage);

	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
	local position = root and root.Position or nil;

	if position then
		SpawnDmgEffect(model, damage, position, char);
	end

	PlayHitSound(plr, position);

	return true
end