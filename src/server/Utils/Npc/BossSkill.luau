local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local BossSkill = {};

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local NpcUtils = ServerUtils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local HealthsData = require(DATA:WaitForChild("HealthsData"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))

local Projectiles = {};
local AliveByBoss = setmetatable({}, { __mode = "k" });
local StepStarted = false;
local Container = nil;

local function Log(message: string)
	if NpcConfig.Skill.Debug then
		print("[BossSkill] " .. message);
	end
end

local function GetContainer(): Folder
	if Container and Container.Parent then
		return Container
	end

	local folder = workspace:FindFirstChild("NpcProjectiles");
	if not folder then
		folder = Instance.new("Folder");
		folder.Name = "NpcProjectiles";
		folder.Parent = workspace;
	end

	Container = folder;
	return folder
end

local function GetTemplate(): Instance?
	local cfg = NpcConfig.Skill;

	local folder = ServerStorage:FindFirstChild(cfg.FolderName);
	if not folder then
		Log("folder ServerStorage." .. cfg.FolderName .. " not found");
		return nil
	end

	local lion = folder:FindFirstChild(cfg.LionName);
	if not lion then
		Log(cfg.LionName .. " not found inside " .. cfg.FolderName);
		return nil
	end

	if lion:IsA("BasePart") then
		return lion
	end

	if lion:IsA("Model") then
		if not lion.PrimaryPart then
			local part = lion:FindFirstChildWhichIsA("BasePart", true);
			if not part then
				Log(cfg.LionName .. " model has no BasePart");
				return nil
			end
			lion.PrimaryPart = part;
		end
		return lion
	end

	Log(cfg.LionName .. " must be a MeshPart or a Model");
	return nil
end

local function GetOrigin(model: Model): (Vector3?, CFrame?)
	local cfg = NpcConfig.Skill;

	local attachment = model:FindFirstChild(cfg.AttachmentName, true);
	if attachment and attachment:IsA("Attachment") then
		return attachment.WorldPosition, attachment.WorldCFrame
	end

	for _, name in cfg.OriginParts do
		local part = model:FindFirstChild(name, true);
		if part and part:IsA("BasePart") then
			return part.Position, part.CFrame
		end
	end

	local primary = model.PrimaryPart;
	if primary then
		return primary.Position, primary.CFrame
	end

	Log("no origin found on " .. model.Name);
	return nil, nil
end

local function LockProjectile(instance: Instance)
	if instance:IsA("BasePart") then
		instance.Anchored = true;
		instance.CanCollide = false;
		instance.CanTouch = false;
		instance.CanQuery = false;
		instance.Massless = true;
	end

	for _, item in instance:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true;
			item.CanCollide = false;
			item.CanTouch = false;
			item.CanQuery = false;
			item.Massless = true;
		end
	end
end

local function PlaySpawnSound(instance: Instance)
	local sound = instance:FindFirstChild(NpcConfig.Skill.SoundName, true);
	if sound and sound:IsA("Sound") then
		sound.Looped = false;
		pcall(function()
			sound:Play();
		end)
	end
end

local function GetPivot(entry): CFrame
	if entry.isModel then
		return entry.instance:GetPivot()
	end
	return entry.instance.CFrame
end

local function SetPivot(entry, cf: CFrame)
	if entry.isModel then
		entry.instance:PivotTo(cf);
	else
		entry.instance.CFrame = cf;
	end
end

local function DamagePlayer(plr: Player, char: Model, damage: number): (boolean, boolean)
	local hpData = HealthsData[plr.UserId];
	if not hpData then return false, false end
	if hpData._god_mode then return false, false end
	if not hpData._health or hpData._health <= 0 then return false, false end

	local hum = char:FindFirstChildOfClass("Humanoid");
	if not hum or hum.Health <= 0 then return false, false end

	local maxHealth = hpData._max_health or 0;
	local final = NpcConfig.Clamp(damage, NpcConfig.Skill.DamageMaxPercent, maxHealth);
	if final <= 0 then return false, false end

	hpData:TakeDamage(final);

	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
	local position = root and root.Position or nil;

	if position then
		SpawnDmgEffect(plr, final, position, char);
	end

	PlayHitSound(plr, position);

	return true, (hpData._health or 0) <= 0
end

local function Release(entry, index: number)
	local boss = entry.boss;
	if boss then
		local count = AliveByBoss[boss];
		if count then
			count -= 1;
			if count <= 0 then
				AliveByBoss[boss] = nil;
			else
				AliveByBoss[boss] = count;
			end
		end
	end

	if entry.instance and entry.instance.Parent then
		entry.instance:Destroy();
	end

	local last = #Projectiles;
	Projectiles[index] = Projectiles[last];
	Projectiles[last] = nil;
end

local function StepProjectile(entry, dt: number, now: number): boolean
	local instance = entry.instance;
	if not instance or not instance.Parent then return false end

	if now >= entry.hardExpire then return false end
	if entry.softExpire and now >= entry.softExpire then return false end

	local current = GetPivot(entry);
	local nextPos = current.Position + (entry.direction * entry.speed * dt);
	SetPivot(entry, CFrame.new(nextPos) * entry.rotation);

	local parts = workspace:GetPartBoundsInBox(CFrame.new(nextPos) * entry.rotation, entry.hitbox, entry.params);

	for _, hit in parts do
		local model = hit:FindFirstAncestorOfClass("Model");
		while model do
			if model:FindFirstChildOfClass("Humanoid") then break end
			model = model:FindFirstAncestorOfClass("Model");
		end

		if not model then continue end
		if entry.hitList[model] then continue end

		local plr = Players:GetPlayerFromCharacter(model);
		if not plr or not plr.Parent then continue end

		entry.hitList[model] = true;

		local applied, killed = DamagePlayer(plr, model, entry.damage);
		if applied and killed then
			entry.softExpire = math.min(now + NpcConfig.Skill.KillLinger, entry.hardExpire);
		end
	end

	if entry.softExpire and now >= entry.softExpire then
		return false
	end

	return true
end

local function StartStep()
	if StepStarted then return end
	StepStarted = true;

	local accumulator = 0;

	RunService.Heartbeat:Connect(function(dt)
		if #Projectiles == 0 then
			accumulator = 0;
			return
		end

		local rate = NpcConfig.Skill.StepRate;
		local minStep = (rate and rate > 0) and (1 / rate) or 0;

		accumulator += dt;
		if accumulator < minStep then return end

		local step = accumulator;
		accumulator = 0;

		local now = os.clock();

		for index = #Projectiles, 1, -1 do
			local entry = Projectiles[index];
			local ok, alive = pcall(StepProjectile, entry, step, now);
			if not ok or not alive then
				Release(entry, index);
			end
		end
	end)
end

function BossSkill.Fire(model: Model, config, targetPos: Vector3?): boolean
	if not model or not model.Parent then return false end

	local cfg = NpcConfig.Skill;

	local alive = AliveByBoss[model] or 0;
	if alive >= cfg.MaxAlive then
		Log("limit reached");
		return false
	end

	local template = GetTemplate();
	if not template then return false end

	local originPos, originCF = GetOrigin(model);
	if not originPos or not originCF then return false end

	originPos += Vector3.new(0, cfg.SpawnHeight, 0);

	local aim = targetPos;
	if cfg.UseAttachmentDirection or not aim then
		aim = originPos + (originCF.LookVector * 100);
	end

	local flat = Vector3.new(aim.X, originPos.Y, aim.Z);
	if (flat - originPos).Magnitude < 1 then
		flat = originPos + (originCF.LookVector * 100);
	end

	local rotation = CFrame.lookAt(originPos, flat)
		* CFrame.Angles(math.rad(cfg.PitchOffset), math.rad(cfg.YawOffset), 0);

	local direction = rotation.LookVector;
	local spawnCF = CFrame.new(originPos + (direction * cfg.SpawnForward)) * rotation;

	local clone = template:Clone();
	local isModel = clone:IsA("Model");

	LockProjectile(clone);
	clone.Parent = GetContainer();

	if isModel then
		clone:PivotTo(spawnCF);
	else
		clone.CFrame = spawnCF;
	end

	PlaySpawnSound(clone);

	local size = isModel and clone:GetExtentsSize() or clone.Size;

	local params = OverlapParams.new();
	params.FilterType = Enum.RaycastFilterType.Exclude;
	params.FilterDescendantsInstances = { model, GetContainer() };
	params.MaxParts = 0;

	local now = os.clock();

	table.insert(Projectiles, {
		instance = clone,
		isModel = isModel,
		boss = model,
		direction = direction,
		rotation = rotation,
		speed = cfg.Speed,
		damage = config.SkillDamage or cfg.Damage,
		hitbox = size + cfg.HitboxPadding,
		hitList = {},
		params = params,
		hardExpire = now + cfg.MaxLifeTime,
		softExpire = nil,
	});

	AliveByBoss[model] = alive + 1;

	Log("fired from " .. model.Name);

	StartStep();
	return true
end

function BossSkill.Init()
	GetContainer();
	StartStep();
end

return BossSkill;