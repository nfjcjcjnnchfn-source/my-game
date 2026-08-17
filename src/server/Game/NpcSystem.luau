local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local NpcSystem = {};

local Utils = ServerScriptService:WaitForChild("Utils")
local HpAndDmgUtils = Utils:WaitForChild("HealthAndDamage")
local NpcUtils = Utils:WaitForChild("Npc")

local MonsterHealthController = require(HpAndDmgUtils:WaitForChild("MonsterHealthController"))
local NpcAnimator = require(NpcUtils:WaitForChild("NpcAnimator"))
local NpcAttack = require(NpcUtils:WaitForChild("NpcAttack"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local BossSkill = require(NpcUtils:WaitForChild("BossSkill"))
local GiveNpcRewards = require(NpcUtils:WaitForChild("GiveNpcRewards"))

local Ai = NpcConfig.Ai;
local Punch = NpcConfig.Punch;
local Skill = NpcConfig.Skill;

local NpcFolder = nil;
local SpawnFolder = nil;
local TemplatesFolder = nil;

local SpawnPoints = {};
local Respawning = {};

local AiList = setmetatable({}, { __mode = "k" });
local BossList = setmetatable({}, { __mode = "k" });
local RadiusCache = setmetatable({}, { __mode = "k" });

local AiStarted = false;
local TurnStarted = false;

local function FlatDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X;
	local dz = a.Z - b.Z;
	return math.sqrt((dx * dx) + (dz * dz))
end

local function GetRootScale(root: BasePart): number
	local height = root.Size.Y;
	if height <= 0 then return 1 end
	return height / 2
end

local function GetBodyRadius(char: Model, now: number): number
	local cached = RadiusCache[char];
	if cached and (now - cached.t) < Ai.RadiusCacheTtl then
		return cached.r
	end

	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
	local radius = NpcConfig.GetVictimRadius(root and root:IsA("BasePart") and root or nil);

	RadiusCache[char] = { t = now, r = radius };
	return radius
end

local function EnsureGroup(name: string)
	local ok, registered = pcall(function()
		return PhysicsService:IsCollisionGroupRegistered(name);
	end)
	if ok and registered then return end
	pcall(function()
		PhysicsService:RegisterCollisionGroup(name);
	end)
end

local function SetupCollisionGroup()
	EnsureGroup(Ai.CollisionGroup);
	EnsureGroup("Player");

	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(Ai.CollisionGroup, Ai.CollisionGroup, false);
		PhysicsService:CollisionGroupSetCollidable(Ai.CollisionGroup, "Player", false);
	end)
end

local function ApplyHealthDisplay(humanoid: Humanoid)
	if not Ai.ShowHealthBar then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None;
		return
	end

	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject;
	humanoid.HealthDisplayDistance = Ai.DisplayDistance;
	humanoid.NameDisplayDistance = Ai.ShowName and Ai.DisplayDistance or 0;
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged;
end

local function PrepareSpawnPart(point: BasePart)
	point.Anchored = true;
	point.CanCollide = false;
	point.CanQuery = false;
	point.CanTouch = false;
	point.Transparency = 1;
end

local function ResolveSpawnCFrame(model: Model)
	if SpawnPoints[model.Name] then
		return SpawnPoints[model.Name];
	end

	local pivot = model:GetPivot();
	local result = pivot;

	local point = SpawnFolder and SpawnFolder:FindFirstChild(model.Name);
	if point and point:IsA("BasePart") then
		PrepareSpawnPart(point);
	end

	if Ai.SpawnMode == "SpawnPart" and point and point:IsA("BasePart") then
		local bbCF, bbSize = model:GetBoundingBox();
		local modelBottom = bbCF.Position.Y - (bbSize.Y / 2);
		local pivotAboveFeet = pivot.Position.Y - modelBottom;

		local targetY = point.Position.Y + (point.Size.Y / 2) + pivotAboveFeet + Ai.SpawnGap;
		local _, yRotation, _ = pivot:ToOrientation();

		result = CFrame.new(Vector3.new(point.Position.X, targetY, point.Position.Z))
			* CFrame.fromEulerAnglesYXZ(0, yRotation, 0);
	end

	SpawnPoints[model.Name] = result;
	return result;
end

local function SetupTurning(root: BasePart)
	local attachment = root:FindFirstChild("NpcFaceAttachment");
	if not attachment then
		attachment = Instance.new("Attachment");
		attachment.Name = "NpcFaceAttachment";
		attachment.Parent = root;
	end

	local align = root:FindFirstChild("NpcFaceAlign");
	if not align then
		align = Instance.new("AlignOrientation");
		align.Name = "NpcFaceAlign";
		align.Parent = root;
	end

	align.Mode = Enum.OrientationAlignmentMode.OneAttachment;
	align.Attachment0 = attachment;
	align.RigidityEnabled = false;
	align.Responsiveness = Ai.TurnResponsiveness;
	align.MaxAngularVelocity = Ai.MaxTurnSpeed;
	align.MaxTorque = math.huge;
	align.CFrame = CFrame.fromMatrix(Vector3.zero, root.CFrame.RightVector, root.CFrame.UpVector);

	return align
end

local function PrepareModel(model: Model, config)
	local humanoid = model:FindFirstChildOfClass("Humanoid");
	if not humanoid then return nil end

	local root = model:FindFirstChild("HumanoidRootPart");
	if not root or not root:IsA("BasePart") then return nil end

	if not model.PrimaryPart then
		model.PrimaryPart = root;
	end

	pcall(function()
		humanoid.AutomaticScalingEnabled = false;
	end)

	humanoid.BreakJointsOnDeath = false;
	humanoid.RequiresNeck = false;

	ApplyHealthDisplay(humanoid);

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			pcall(function()
				part.CollisionGroup = Ai.CollisionGroup;
			end)

			if part ~= root then
				part.Massless = true;
			end
		end
	end

	if config.Static then
		pcall(function()
			humanoid.EvaluateStateMachine = false;
		end)

		humanoid.WalkSpeed = 0;
		humanoid.AutoRotate = false;
		humanoid.PlatformStand = false;
		root.Anchored = true;

		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part ~= root then
				part.Anchored = not config.StaticAnimated;
			end
		end

		return humanoid
	end

	humanoid.WalkSpeed = config.WalkSpeed or 16;
	humanoid.PlatformStand = false;
	humanoid.AutoRotate = false;

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false;
			pcall(function()
				part:SetNetworkOwner(nil);
			end)
		end
	end

	for _, state in {
		Enum.HumanoidStateType.Ragdoll,
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Climbing,
		Enum.HumanoidStateType.Swimming,
		} do
		pcall(function()
			humanoid:SetStateEnabled(state, false);
		end)
	end

	return humanoid
end

local function CollapseModel(model: Model, humanoid: Humanoid, config)
	pcall(function()
		humanoid.EvaluateStateMachine = true;
	end)
	pcall(function()
		humanoid.PlatformStand = true;
	end)

	local root = model.PrimaryPart;

	local align = root and root:FindFirstChild("NpcFaceAlign");
	if align then
		align:Destroy();
	end

	local faceAttachment = root and root:FindFirstChild("NpcFaceAttachment");
	if faceAttachment then
		faceAttachment:Destroy();
	end

	if config.Static and config.CollapseOnDeath == false then
		return
	end

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false;
			part.Massless = false;
			pcall(function()
				part:SetNetworkOwner(nil);
			end)
		end
	end

	local ok = pcall(function()
		model:BreakJoints();
	end)

	if not ok then
		for _, joint in model:GetDescendants() do
			if joint:IsA("Motor6D") or joint:IsA("Weld") or joint:IsA("WeldConstraint") then
				joint:Destroy();
			end
		end
	end
end

local function BuildPlayerSnapshot(now: number)
	local snapshot = {};

	for _, plr in Players:GetPlayers() do
		local char = plr.Character;
		if not char then continue end

		local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
		if not root then continue end

		local hum = char:FindFirstChildOfClass("Humanoid");
		if not hum or hum.Health <= 0 then continue end

		table.insert(snapshot, {
			plr = plr,
			char = char,
			pos = root.Position,
			radius = GetBodyRadius(char, now),
		});
	end

	return snapshot
end

local function FindNearest(snapshot, fromPos: Vector3, leashPos: Vector3, aggro: number)
	local best = nil;
	local bestDist = math.huge;

	for _, entry in snapshot do
		if FlatDistance(entry.pos, leashPos) > aggro then continue end

		local dist = FlatDistance(entry.pos, fromPos);
		if dist < bestDist then
			bestDist = dist;
			best = entry;
		end
	end

	return best, bestDist
end

local function FaceTowards(state, targetPos: Vector3)
	local align = state.align;
	if not align or not align.Parent then return end

	local rootPos = state.root.Position;
	local flat = Vector3.new(targetPos.X, rootPos.Y, targetPos.Z);
	if (flat - rootPos).Magnitude < 0.5 then return end

	local look = CFrame.lookAt(rootPos, flat);
	align.CFrame = CFrame.fromMatrix(Vector3.zero, look.RightVector, look.UpVector);
end

local function MoveThrottled(state, targetPos: Vector3, now: number)
	local last = state.lastMoveTarget;
	local needMove = (not last)
		or ((targetPos - last).Magnitude > Ai.MoveRefreshDist)
		or ((now - state.lastMoveTime) > Ai.MoveRefreshTime);

	if not needMove then return end

	state.lastMoveTarget = targetPos;
	state.lastMoveTime = now;
	state.humanoid:MoveTo(targetPos);
end

local function StopMoving(state)
	if state.stopped then return end
	state.stopped = true;
	state.lastMoveTarget = nil;
	state.humanoid:MoveTo(state.root.Position);
end

local function StepNpc(state, now: number, snapshot)
	local model = state.model;
	if not model.Parent then
		AiList[model] = nil;
		return
	end

	local hpData = state.hpData;
	if not hpData or hpData:IsDead() then
		AiList[model] = nil;
		return
	end

	local humanoid = state.humanoid;
	local root = state.root;
	if not root.Parent or humanoid.Health <= 0 then return end

	local config = state.config;
	local aggro = config.AggroRadius or 100;
	local cooldown = config.AttackCooldown or 1.2;
	local rootPos = root.Position;

	local target, targetDist = FindNearest(snapshot, rootPos, state.spawnPos, aggro);

	if target then
		state.mode = "chase";

		local reach = NpcConfig.GetPunchReach(state.scale, target.radius, config);
		local strike = reach * (Punch.ApproachFactor or 1);

		FaceTowards(state, target.pos);

		if targetDist <= strike then
			StopMoving(state);

			if (now - state.lastAttack) >= cooldown then
				state.lastAttack = now;

				if state.animator then
					state.animator:Punch();
				end

				task.delay(Punch.Windup, function()
					if not model.Parent then return end
					if state.hpData and state.hpData:IsDead() then return end
					pcall(NpcAttack, model, config, state.scale);
				end)
			end
		else
			state.stopped = false;
			MoveThrottled(state, target.pos, now);
		end

		return
	end

	if state.mode == "idle" then return end

	local homeDist = FlatDistance(rootPos, state.spawnPos);

	if homeDist <= Ai.HomeTolerance then
		state.mode = "idle";
		StopMoving(state);

		local align = state.align;
		if align and align.Parent then
			align.CFrame = CFrame.fromMatrix(Vector3.zero, state.spawnCF.RightVector, state.spawnCF.UpVector);
		end
	else
		state.mode = "return";
		state.stopped = false;
		FaceTowards(state, state.spawnPos);
		MoveThrottled(state, state.spawnPos, now);
	end
end

local function StepBoss(state, now: number, snapshot)
	local model = state.model;
	if not model.Parent then
		BossList[model] = nil;
		return
	end

	local hpData = state.hpData;
	if not hpData or hpData:IsDead() then
		BossList[model] = nil;
		return
	end

	local humanoid = state.humanoid;
	if humanoid.Health <= 0 then return end

	local root = state.root;
	if not root.Parent then return end

	local config = state.config;
	local aggro = config.AggroRadius or 300;
	local cooldown = config.SkillCooldown or Skill.Cooldown;

	local target = FindNearest(snapshot, root.Position, state.spawnPos, aggro);

	if not target then
		state.aimPos = nil;
		return
	end

	state.aimPos = target.pos;

	if (now - state.lastSkill) < cooldown then return end

	local look = root.CFrame.LookVector;
	local lookFlat = Vector3.new(look.X, 0, look.Z);
	if lookFlat.Magnitude < 0.01 then return end

	local toTarget = target.pos - root.Position;
	toTarget = Vector3.new(toTarget.X, 0, toTarget.Z);
	if toTarget.Magnitude < 0.5 then return end

	if lookFlat.Unit:Dot(toTarget.Unit) < (Skill.FaceThreshold or 0.9) then return end

	state.lastSkill = now;

	if state.animator then
		state.animator:PlaySkill();
	end

	local plr = target.plr;

	task.delay(Skill.Windup, function()
		if not model.Parent then return end
		if state.hpData and state.hpData:IsDead() then return end

		local aim = nil;
		local char = plr and plr.Character;
		if char then
			local victimRoot = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
			if victimRoot then
				aim = victimRoot.Position;
			end
		end

		if not aim then
			aim = state.aimPos;
		end

		pcall(BossSkill.Fire, model, config, aim);
	end)
end

local function StartBossTurning()
	if TurnStarted then return end
	TurnStarted = true;

	RunService.Heartbeat:Connect(function(dt)
		if next(BossList) == nil then return end

		local alpha = math.clamp(dt * (Skill.TurnSpeed or 4), 0, 1);

		for _, state in pairs(BossList) do
			local model = state.model;
			if not model.Parent then continue end

			local hpData = state.hpData;
			if hpData and hpData:IsDead() then continue end

			local root = state.root;
			if not root.Parent or not root.Anchored then continue end

			local aim = state.aimPos;
			if not aim then continue end

			local current = root.CFrame;
			local flat = Vector3.new(aim.X, current.Position.Y, aim.Z);
			if (flat - current.Position).Magnitude < 0.5 then continue end

			root.CFrame = current:Lerp(CFrame.lookAt(current.Position, flat), alpha);
		end
	end)
end

local function StartAi()
	if AiStarted then return end
	AiStarted = true;

	task.spawn(function()
		while task.wait(Ai.Interval) do
			local hasNpc = next(AiList) ~= nil;
			local hasBoss = next(BossList) ~= nil;
			if not hasNpc and not hasBoss then continue end

			local now = os.clock();
			local snapshot = BuildPlayerSnapshot(now);
			if #snapshot == 0 then continue end

			if hasNpc then
				for _, state in pairs(AiList) do
					pcall(StepNpc, state, now, snapshot);
				end
			end

			if hasBoss then
				for _, state in pairs(BossList) do
					pcall(StepBoss, state, now, snapshot);
				end
			end
		end
	end)
end

local Setup;

local function Respawn(modelName: string)
	if Respawning[modelName] then return end
	Respawning[modelName] = true;

	task.delay(NpcConfig.GetRespawnDelay(modelName), function()
		Respawning[modelName] = nil;

		local template = TemplatesFolder:FindFirstChild(modelName);
		if not template then return end

		local newModel = template:Clone();
		newModel.Parent = NpcFolder;

		local savedCF = SpawnPoints[modelName];
		if savedCF then
			newModel:PivotTo(savedCF);
		end

		pcall(Setup, newModel, true);
	end)
end

function Setup(model: Model, isRespawn: boolean?)
	if not model:IsA("Model") then return end
	if not model:FindFirstChildOfClass("Humanoid") then return end

	local modelName = model.Name;

	if not TemplatesFolder:FindFirstChild(modelName) then
		local template = model:Clone();
		template.Parent = TemplatesFolder;
	end

	model:SetAttribute("KilledBy", nil);

	local config = NpcConfig.Get(modelName);
	local spawnCF = ResolveSpawnCFrame(model);

	local humanoid = PrepareModel(model, config);
	if not humanoid then return end

	local root = model.PrimaryPart;
	if not root then return end

	if not isRespawn and Ai.SpawnMode == "SpawnPart" then
		model:PivotTo(spawnCF);
	end

	if isRespawn then
		root.Anchored = config.Static == true;
	end

	local hpData = MonsterHealthController.register(
		model,
		config.MaxHealth,
		config.RegenInterval,
		config.RegenDivider
	);

	if not hpData then return end

	local scale = GetRootScale(root);
	local radius = math.max(root.Size.X, root.Size.Z) / 2;

	local animator = NpcAnimator.new(model, humanoid);

	if config.Static then
		if config.IsBoss then
			BossList[model] = {
				model = model,
				humanoid = humanoid,
				root = root,
				hpData = hpData,
				config = config,
				animator = animator,
				spawnCF = spawnCF,
				spawnPos = spawnCF.Position,
				aimPos = nil,
				lastSkill = 0,
			};
		end
	else
		AiList[model] = {
			model = model,
			humanoid = humanoid,
			root = root,
			hpData = hpData,
			config = config,
			animator = animator,
			radius = radius,
			scale = scale,
			align = SetupTurning(root),
			spawnCF = spawnCF,
			spawnPos = spawnCF.Position,
			mode = "idle",
			stopped = true,
			lastAttack = 0,
			lastMoveTime = 0,
			lastMoveTarget = nil,
		};
	end

	local handled = false;

	local function HandleDeath()
		if handled then return end
		handled = true;

		AiList[model] = nil;
		BossList[model] = nil;

		if animator then
			animator:Destroy();
		end

		if config.GiveRewards ~= false then
			pcall(GiveNpcRewards, model, config);
		end

		pcall(CollapseModel, model, humanoid, config);

		task.delay(NpcConfig.GetDeathLinger(modelName), function()
			hpData:Disconnect();
			if model.Parent then
				model:Destroy();
			end
		end)

		Respawn(modelName);
	end

	hpData.Died:Connect(HandleDeath);
	humanoid.Died:Connect(HandleDeath);
end

function NpcSystem:Init()
	NpcFolder = workspace:WaitForChild("NPC");
	SpawnFolder = workspace:FindFirstChild("NPC_Spawn");

	TemplatesFolder = ServerStorage:FindFirstChild("NpcTemplates");
	if not TemplatesFolder then
		TemplatesFolder = Instance.new("Folder");
		TemplatesFolder.Name = "NpcTemplates";
		TemplatesFolder.Parent = ServerStorage;
	end

	SetupCollisionGroup();
	MonsterHealthController.StartGlobalRegen();
	BossSkill.Init();
	StartBossTurning();
	StartAi();

	for _, model in NpcFolder:GetChildren() do
		if model:IsA("Model") then
			pcall(Setup, model);
		end
	end
end

return NpcSystem;