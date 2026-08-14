local NpcConfig = {};


NpcConfig.Configs = {

	["Boss_1"] = {
		MaxHealth = 10000000000,
		AttackDamage = 0,
		RecoilDamage = 0,

		RegenInterval = 2,
		RegenDivider = 25,

		Static = true,
	},


	["Angel_1"] = {
		MaxHealth = 5000000,
		AttackDamage = 5000000,
		RecoilDamage = 500000,

		RegenInterval = 2,
		RegenDivider = 25,

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
	},

	["Demon_1"] = {
		MaxHealth = 5000000,
		AttackDamage = 5000000,
		RecoilDamage = 500000,

		RegenInterval = 2,
		RegenDivider = 25,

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

	RegenInterval = 2,
	RegenDivider = 25,

	WalkSpeed = 16,
	AggroRadius = 100,
	AttackRange = 4,
	AttackCooldown = 1.2,
};

function NpcConfig.Get(modelName: string)
	local base = modelName:match("^(.-)_SpawnPart") or modelName;
	return NpcConfig.Configs[base] or NpcConfig.Default
end

return NpcConfig;