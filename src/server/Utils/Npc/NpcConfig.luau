local NpcConfig = {};

NpcConfig.Configs = {

	["Boss_1"] = {
		MaxHealth = 10000000000,
		AttackDamage = 0,
		RecoilDamage = 0,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 0,
		IsBoss = true,

		Static = true,
	},

	["Angel_1"] = {
		MaxHealth = 5000000,
		AttackDamage = 5000000,
		RecoilDamage = 500000,

		AttackMaxPercent = nil,
		RecoilMaxPercent = nil,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 10,
		IsBoss = false,

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
	},

	["Demon_1"] = {
		MaxHealth = 5000000,
		AttackDamage = 5000000,
		RecoilDamage = 500000,

		AttackMaxPercent = nil,
		RecoilMaxPercent = nil,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 10,
		IsBoss = false,

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
	},
};

NpcConfig.Default = {
	MaxHealth = 5000000,
	AttackDamage = 5000000,
	RecoilDamage = 500000,

	AttackMaxPercent = nil,
	RecoilMaxPercent = nil,

	RegenInterval = 2,
	RegenDivider = 25,

	BloodlineCost = 10,
	IsBoss = false,

	WalkSpeed = 16,
	AggroRadius = 100,
	AttackRange = 4,
	AttackCooldown = 1.2,
};

function NpcConfig.GetBaseName(modelName: string): string
	return modelName:match("^(.-)_SpawnPart") or modelName
end

function NpcConfig.Get(modelName: string)
	local base = NpcConfig.GetBaseName(modelName);
	return NpcConfig.Configs[base] or NpcConfig.Default
end

function NpcConfig.IsBoss(modelName: string): boolean
	local config = NpcConfig.Get(modelName);
	return config.IsBoss == true
end

function NpcConfig.Clamp(damage: number, percent: number?, maxHealth: number?): number
	if not percent or not maxHealth then
		return damage
	end

	local cap = maxHealth * (percent / 100);
	if cap <= 0 then
		return damage
	end

	return math.min(damage, cap)
end

return NpcConfig;