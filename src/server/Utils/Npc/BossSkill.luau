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

local MOVERS = {
	BodyVelocity = true,
	BodyForce = true,
	BodyGyro = true,
	BodyThrust = true,
	BodyPosition = true,
	RocketPropulsion = true,
	LinearVelocity = true,
	AngularVelocity = true,
	AlignPosition = true,
	AlignOrientation = true,
	VectorForce = true,
	Torque = true,
};

local DEFAULT_FORWARD = Vector3.new(0, 0, -1);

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

	local humanoid = model:FindFirstChildOfClass("Humanoid");
	local rootPart = humanoid and humanoid.RootPart;
	if rootPart then
		return rootPart.Position, rootPart.CFrame
	end

	local anyPart = model:FindFirstChildWhichIsA("BasePart", true);
	if anyPart then
		return anyPart.Position, anyPart.CFrame
	end

	local pivot = model:GetPivot();
	return pivot.Position, pivot
end

local function StripMovers(instance: Instance)
	for _, item in instance:GetDescendants() do
		if MOVERS[item.ClassName] then
			item:Destroy();
		end
	end
end

local function LockPart(part: BasePart)
	part.Anchored = true;
	part.CanCollide = false;
	part.CanTouch = false;
	part.CanQuery = false;
	part.Massless = true;
	part.AssemblyLinearVelocity = Vector3.zero;
	part.AssemblyAngularVelocity = Vector3.zero;
end

local function LockProjectile(instance: Instance)
	StripMovers(instance);

	if instance:IsA("BasePart") then
		LockPart(instance);
	end

	for _, item in instance:GetDescendants() do
		if item:IsA("BasePart") then
			LockPart(item);
		end
	end
end

local function PlaySpawnSound(instance: Instance)
	local sound = instance:FindFirstChild(NpcConfig.Skill.SoundName, true);
	if not sound or not sound:IsA("Sound") then return end

	sound.Looped = false;
	sound.PlayOnRemove = false;

	pcall(function()
		sound:Stop();
		sound.TimePosition = 0;
		sound:Play();
	end)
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

	local cfg = NpcConfig.Skill;

	local current = GetPivot(entry);
	local fromPos = current.Position;
	local travel = entry.speed * dt;
	local toPos = fromPos + (entry.direction * travel);

	SetPivot(entry, CFrame.new(toPos) * entry.rotation);

	local dir = entry.flatDir;
	local segLength = math.max(travel, 0.001);

	local checkHeight = not cfg.IgnoreHeight;
	local yMin = math.min(fromPos.Y, toPos.Y) - cfg.DownReach;
	local yMax = math.max(fromPos.Y, toPos.Y) + cfg.UpReach;

	for _, plr in Players:GetPlayers() do
		if not plr.Parent then continue end

		local char = plr.Character;
		if not char then continue end
		if entry.hitList[char] then continue end

		local hum = char:FindFirstChildOfClass("Humanoid");
		if not hum or hum.Health <= 0 then continue end

		local victimRoot = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
		if not victimRoot then continue end

		local victimPos = victimRoot.Position;

		if checkHeight and (victimPos.Y < yMin or victimPos.Y > yMax) then continue end

		local relX = victimPos.X - fromPos.X;
		local relZ = victimPos.Z - fromPos.Z;

		local along = math.clamp((relX * dir.X) + (relZ * dir.Z), 0, segLength);

		local closestX = fromPos.X + (dir.X * along);
		local closestZ = fromPos.Z + (dir.Z * along);

		local offX = victimPos.X - closestX;
		local offZ = victimPos.Z - closestZ;

		local victimRadius = math.max(
			math.max(victimRoot.Size.X, victimRoot.Size.Z) / 2,
			cfg.MinVictimRadius
		);

		local limit = cfg.HitRadius + victimRadius;
		if ((offX * offX) + (offZ * offZ)) > (limit * limit) then continue end

		entry.hitList[char] = true;

		local applied, killed = DamagePlayer(plr, char, entry.damage);

		if applied and killed then
			entry.softExpire = math.min(now + cfg.KillLinger, entry.hardExpire);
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
		if minStep > 0 and accumulator < minStep then return end

		local step = accumulator;
		accumulator = 0;

		local now = os.clock();

		for index = #Projectiles, 1, -1 do
			local entry = Projectiles[index];
			local ok, alive = pcall(StepProjectile, entry, step, now);
			if not ok then
				Log("step error: " .. tostring(alive));
			end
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

	rotation = rotation - rotation.Position;

	local direction = rotation.LookVector;

	local flatDir = Vector3.new(direction.X, 0, direction.Z);
	if flatDir.Magnitude < 0.001 then
		flatDir = DEFAULT_FORWARD;
	else
		flatDir = flatDir.Unit;
	end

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

	local now = os.clock();

	table.insert(Projectiles, {
		instance = clone,
		isModel = isModel,
		boss = model,
		direction = direction,
		flatDir = flatDir,
		rotation = rotation,
		speed = cfg.Speed,
		damage = config.SkillDamage or cfg.Damage,
		hitList = {},
		hardExpire = now + cfg.MaxLifeTime,
		softExpire = nil,
	});

	AliveByBoss[model] = alive + 1;

	Log("fired speed " .. tostring(cfg.Speed) .. " radius " .. tostring(cfg.HitRadius));

	StartStep();
	return true
end

function BossSkill.Init()
	GetContainer();
	StartStep();
end

return BossSkill;