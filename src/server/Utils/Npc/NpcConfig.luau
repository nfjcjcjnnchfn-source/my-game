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
	HitRadius = 4,
	ForwardOffset = 2,
	UpReach = 8,
	DownReach = 14,
	MinVictimRadius = 0.5,
	MinHitRadius = 4,
	Windup = 0.15,
	MaxTargets = 8,
	FadeIn = 0.05,
	Alternate = true,
	ApproachFactor = 0.7,
	SoundId = "",
	SoundVolume = 0.5,
	SoundRange = 60,
	SwingSound = "Punch_Sound",
	SwingRange = 220,
	SwingInterval = 0.05,
};

NpcConfig.Stomp = {
	HitRadius = 7,
	MinHitRadius = 6,
	UpReach = 10,
	DownReach = 14,
	MaxTargets = 10,
	MinVictimRadius = 0.5,
};

NpcConfig.Skill = {
	FolderName = "NpcAssets",
	LionName = "Lion",
	SoundName = "Skill1_Sound",
	AttachmentName = "LionSpawn",
	UseAttachmentDirection = false,
	Cooldown = 2,
	Windup = 0.35,
	Speed = 600,
	MaxLifeTime = 1.8,
	KillLinger = 0.15,
	HitRadius = 16,
	IgnoreHeight = true,
	UpReach = 40,
	DownReach = 2000,
	MinVictimRadius = 0.5,
	SpawnForward = 5,
	SpawnHeight = 0,
	YawOffset = 0,
	PitchOffset = 0,
	MaxAlive = 4,
	StepRate = 0,
	TurnSpeed = 6,
	FaceThreshold = 0.75,
	Debug = false,
	OriginParts = { "Torso", "UpperTorso", "HumanoidRootPart" },
	Damage = 500000000,
	DamageMaxPercent = nil,
};

NpcConfig.GodSkill = {
	ToolName = "Hercules",
	FolderName = "Combats",
	Chance = 0.2,
	AcquiredGui = "GodSkillAcquiredTxt",
	FailedGui = "NoSkillAcquiredTxt",
	AcquiredSound = "GodSkillAcquired_Sound",
	FailedSound = "NoGodSkillAcquired_Sound",
	Duration = 3,
};

NpcConfig.Factions = {
	{ Key = "angel", Name = "Angel" },
	{ Key = "demon", Name = "Demon" },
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
		GiveRewards = true,
		GodSkill = true,

		Static = true,
		StaticAnimated = true,
		CollapseOnDeath = true,

		AggroRadius = 700,
		SkillCooldown = 2,
		SkillDamage = 500000000,
		DeathLinger = 4,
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
		Faction = "Angel",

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
		Faction = "Demon",

		WalkSpeed = 16,
		AggroRadius = 100,
		AttackRange = 4,
		AttackCooldown = 1.2,
		RespawnDelay = 8,
	},

	["Angel_2"] = {
		MaxHealth = 25000000000000,
		AttackDamage = 1300000000000,
		RecoilDamage = 130000000000,

		AttackMaxPercent = nil,
		RecoilMaxPercent = nil,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 300,
		IsBoss = false,
		GiveRewards = true,
		Faction = "Angel",

		WalkSpeed = 18,
		AggroRadius = 120,
		AttackRange = 4,
		AttackCooldown = 1.1,
		RespawnDelay = 10,
	},

	["Demon_2"] = {
		MaxHealth = 25000000000000,
		AttackDamage = 1300000000000,
		RecoilDamage = 130000000000,

		AttackMaxPercent = nil,
		RecoilMaxPercent = nil,

		RegenInterval = 2,
		RegenDivider = 25,

		BloodlineCost = 300,
		IsBoss = false,
		GiveRewards = true,
		Faction = "Demon",

		WalkSpeed = 18,
		AggroRadius = 120,
		AttackRange = 4,
		AttackCooldown = 1.1,
		RespawnDelay = 10,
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
	Faction = nil,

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

function NpcConfig.GetFaction(config): string?
	if type(config) ~= "table" then return nil end

	local faction = config.Faction;
	if type(faction) ~= "string" or faction == "" then
		return nil
	end

	for _, entry in NpcConfig.Factions do
		if faction:lower() == entry.Key then
			return entry.Name
		end
	end

	return faction
end

function NpcConfig.GetFactionFromName(modelName: any): string?
	if type(modelName) ~= "string" or modelName == "" then
		return nil
	end

	local lowered = modelName:lower();

	for _, entry in NpcConfig.Factions do
		if lowered:find(entry.Key, 1, true) then
			return entry.Name
		end
	end

	return nil
end

function NpcConfig.ResolveFaction(modelName: any, config): string?
	local faction = NpcConfig.GetFaction(config);
	if faction then
		return faction
	end

	return NpcConfig.GetFactionFromName(modelName)
end

function NpcConfig.GetRespawnDelay(modelName: string): number
	local config = NpcConfig.Get(modelName);
	return config.RespawnDelay or NpcConfig.Ai.RespawnDelay
end

function NpcConfig.GetDeathLinger(modelName: string): number
	local config = NpcConfig.Get(modelName);
	return config.DeathLinger or NpcConfig.Ai.DeathLinger
end

function NpcConfig.GetVictimRadius(root: BasePart?): number
	local minRadius = NpcConfig.Punch.MinVictimRadius;
	if not root then return minRadius end

	local radius = math.max(root.Size.X, root.Size.Z) / 2;
	return math.max(radius, minRadius)
end

function NpcConfig.GetPunchReach(scale: number?, victimRadius: number?, config): number
	local punch = NpcConfig.Punch;
	local mult = (scale and scale > 0) and scale or 1;

	local radius = math.max(punch.HitRadius * mult, punch.MinHitRadius);
	local forward = punch.ForwardOffset * mult;
	local extra = (config and config.AttackRange or 0) * mult * 0.25;

	return forward + radius + extra + (victimRadius or punch.MinVictimRadius)
end

function NpcConfig.GetStompReach(scale: number?): number
	local stomp = NpcConfig.Stomp;
	local mult = (scale and scale > 0) and scale or 1;

	return math.max(stomp.HitRadius * mult, stomp.MinHitRadius)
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