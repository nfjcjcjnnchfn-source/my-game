local NpcConfig = {};

NpcConfig.Animations = {
	Idle = "rbxassetid://507766666",
	Run = "rbxassetid://507767714",
	PunchLeft = "rbxassetid://102945492378338",
	PunchRight = "rbxassetid://104162796794141",
	BossSkill = "rbxassetid://74881259137645",
};

NpcConfig.Ai = {
	Interval = 0.2,
	HomeTolerance = 3,
	MoveRefreshDist = 3,
	MoveRefreshTime = 3,
	TurnResponsiveness = 20,
	MaxTurnSpeed = 5,
	DeathLinger = 3,
	RespawnDelay = 8,
	SpawnMode = "Original",
	SpawnGap = 0.05,
	CollisionGroup = "NPC",
	RadiusCacheTtl = 2,
	ShowHealthBar = true,
	ShowName = false,
	DisplayDistance = 250,
};

NpcConfig.Punch = {
	HitboxSize = Vector3.new(5, 4, 5),
	ForwardDivider = 4,
	Windup = 0.15,
	DistanceBonus = 2,
	MaxTargets = 8,
	FadeIn = 0.05,
	Alternate = true,
	ApproachFactor = 0.7,
	SoundId = "",
	SoundVolume = 0.5,
	SoundRange = 60,
};

NpcConfig.Skill = {
	FolderName = "NpcAssets",
	LionName = "Lion",
	SoundName = "Skill1_Sound",
	AttachmentName = "LionSpawn",
	UseAttachmentDirection = false,
	Cooldown = 1.5,
	Windup = 0.35,
	Speed = 220,
	MaxLifeTime = 1.8,
	KillLinger = 0.15,
	HitboxPadding = Vector3.new(2, 8, 2),
	SpawnForward = 5,
	SpawnHeight = 0,
	YawOffset = 0,
	PitchOffset = 0,
	MaxAlive = 4,
	StepRate = 0,
	TurnSpeed = 4,
	FaceThreshold = 0.9,
	Debug = false,
	OriginParts = { "Torso", "UpperTorso", "HumanoidRootPart" },
	Damage = 500000000,
	DamageMaxPercent = nil,
};

NpcConfig.Configs = {

	["Boss_1"] = {
		MaxHealth = 10000000000,
		AttackDamage = 500000000,
		RecoilDamage = 50000000,

		AttackMaxPercent = nil,
		RecoilMaxPercent = nil,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 0,
		IsBoss = true,
		GiveRewards = false,

		Static = true,
		StaticAnimated = true,

		AggroRadius = 300,
		SkillCooldown = 1.5,
		SkillDamage = 500000000,
		RespawnDelay = 10,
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
		GiveRewards = true,

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
		RespawnDelay = 8,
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
		GiveRewards = true,

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
		RespawnDelay = 8,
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
	GiveRewards = true,

	WalkSpeed = 16,
	AggroRadius = 100,
	AttackRange = 4,
	AttackCooldown = 1.2,
	RespawnDelay = 8,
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

function NpcConfig.GetRespawnDelay(modelName: string): number
	local config = NpcConfig.Get(modelName);
	return config.RespawnDelay or NpcConfig.Ai.RespawnDelay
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