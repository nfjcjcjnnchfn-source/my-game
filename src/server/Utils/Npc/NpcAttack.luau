local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local NpcUtils = ServerUtils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local HealthsData = require(DATA:WaitForChild("HealthsData"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))

local function ResolveChar(part: BasePart, ownerModel: Model): Model?
	local model = part:FindFirstAncestorOfClass("Model");

	while model do
		if model == ownerModel then return nil end
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model");
	end

	return nil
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
	local mult = scale and scale > 0 and scale or 1;

	local size = punch.HitboxSize * mult;
	local cf = root.CFrame * CFrame.new(0, 0, -size.Z / punch.ForwardDivider);

	local params = OverlapParams.new();
	params.FilterType = Enum.RaycastFilterType.Exclude;
	params.FilterDescendantsInstances = { model };
	params.MaxParts = 0;

	local parts = workspace:GetPartBoundsInBox(cf, size, params);
	if #parts == 0 then return false end

	local maxDistance = (size.Z / 2) + (punch.DistanceBonus * mult);
	local rootPos = root.Position;

	local seen = {};
	local hits = 0;
	local hitAny = false;

	for _, part in parts do
		if hits >= punch.MaxTargets then break end

		local char = ResolveChar(part, model);
		if not char then continue end
		if seen[char] then continue end
		seen[char] = true;

		local plr = Players:GetPlayerFromCharacter(char);
		if not plr or not plr.Parent then continue end

		local victimRoot = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
		if not victimRoot then continue end

		local dx = victimRoot.Position.X - rootPos.X;
		local dz = victimRoot.Position.Z - rootPos.Z;
		if math.sqrt((dx * dx) + (dz * dz)) > maxDistance + (victimRoot.Size.X / 2) then continue end

		hits += 1;

		if ApplyDamage(plr, char, config) then
			hitAny = true;
		end
	end

	return hitAny
end