local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local NpcUtils = ServerUtils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local HealthsData = require(DATA:WaitForChild("HealthsData"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local PlayPunchSound = require(PunchesUtils:WaitForChild("PlayPunchSound"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))

local DEFAULT_FORWARD = Vector3.new(0, 0, -1);

local function FlatDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X;
	local dz = a.Z - b.Z;
	return math.sqrt((dx * dx) + (dz * dz))
end

local function ApplyDamage(plr: Player, char: Model, config): boolean
	local hpData = HealthsData[plr.UserId];
	if not hpData then return false end
	if hpData._god_mode then return false end
	if not hpData._health or hpData._health <= 0 then return false end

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

return function(model: Model, config, scale: number?): boolean
	if not model or not model.Parent then return false end

	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart");
	if not root or not root:IsA("BasePart") or not root.Parent then return false end

	local hum = model:FindFirstChildOfClass("Humanoid");
	if not hum or hum.Health <= 0 then return false end

	local punch = NpcConfig.Punch;
	local mult = (scale and scale > 0) and scale or 1;

	local rootCF = root.CFrame;
	local rootPos = rootCF.Position;

	PlayPunchSound(rootPos);

	local look = rootCF.LookVector;
	local lookFlat = Vector3.new(look.X, 0, look.Z);
	if lookFlat.Magnitude < 0.001 then
		lookFlat = DEFAULT_FORWARD;
	else
		lookFlat = lookFlat.Unit;
	end

	local center = rootPos + (lookFlat * (punch.ForwardOffset * mult));
	local radius = math.max(punch.HitRadius * mult, punch.MinHitRadius);

	local upLimit = rootPos.Y + (punch.UpReach * mult);
	local downLimit = rootPos.Y - (punch.DownReach * mult);

	local hits = 0;
	local hitAny = false;

	for _, plr in Players:GetPlayers() do
		if hits >= punch.MaxTargets then break end
		if not plr.Parent then continue end

		local char = plr.Character;
		if not char or char == model then continue end

		local victimHum = char:FindFirstChildOfClass("Humanoid");
		if not victimHum or victimHum.Health <= 0 then continue end

		local victimRoot = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
		if not victimRoot then continue end

		local victimPos = victimRoot.Position;
		if victimPos.Y > upLimit or victimPos.Y < downLimit then continue end

		local victimRadius = NpcConfig.GetVictimRadius(victimRoot);
		if FlatDistance(victimPos, center) > (radius + victimRadius) then continue end

		hits += 1;

		if ApplyDamage(plr, char, config) then
			hitAny = true;
		end
	end

	return hitAny
end