local NpcAnimator = {};
NpcAnimator.__index = NpcAnimator;

local NpcConfig = require(script.Parent:WaitForChild("NpcConfig"))

local BASE_SPEED = 16

local function ResolveAnimation(name: string, fallbackId: string): string
	local provided = script:FindFirstChild(name);
	if provided and provided:IsA("Animation") and provided.AnimationId ~= "" then
		return provided.AnimationId
	end
	return fallbackId or ""
end

local function LoadTrack(animator: Animator, id: string, name: string)
	if not id or id == "" then return nil end

	local anim = Instance.new("Animation");
	anim.Name = name;
	anim.AnimationId = id;

	local ok, track = pcall(function()
		return animator:LoadAnimation(anim);
	end)

	anim:Destroy();

	if ok and track then
		return track
	end

	return nil
end

local function SetupSound(model: Model): Sound?
	local punch = NpcConfig.Punch;
	if not punch.SoundId or punch.SoundId == "" then return nil end

	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart");
	if not root or not root:IsA("BasePart") then return nil end

	local sound = root:FindFirstChild("NpcPunchSound");
	if not sound then
		sound = Instance.new("Sound");
		sound.Name = "NpcPunchSound";
		sound.Parent = root;
	end

	sound.SoundId = punch.SoundId;
	sound.Volume = punch.SoundVolume or 0.5;
	sound.Looped = false;
	sound.RollOffMaxDistance = punch.SoundRange or 60;

	return sound
end

function NpcAnimator.new(model: Model, humanoid: Humanoid)
	local self = setmetatable({}, NpcAnimator);

	local animator = humanoid:FindFirstChildOfClass("Animator");
	if not animator then
		animator = Instance.new("Animator");
		animator.Parent = humanoid;
	end

	local ids = NpcConfig.Animations;

	self._humanoid = humanoid;
	self._idle = LoadTrack(animator, ResolveAnimation("Idle", ids.Idle), "NpcIdle");
	self._run = LoadTrack(animator, ResolveAnimation("Run", ids.Run), "NpcRun");
	self._punchLeft = LoadTrack(animator, ResolveAnimation("PunchLeft", ids.PunchLeft), "NpcPunchLeft");
	self._punchRight = LoadTrack(animator, ResolveAnimation("PunchRight", ids.PunchRight), "NpcPunchRight");
	self._skill = LoadTrack(animator, ResolveAnimation("BossSkill", ids.BossSkill), "NpcBossSkill");
	self._sound = SetupSound(model);
	self._side = 1;
	self._state = nil;
	self._conns = {};

	if self._idle then
		self._idle.Priority = Enum.AnimationPriority.Idle;
		self._idle.Looped = true;
	end
	if self._run then
		self._run.Priority = Enum.AnimationPriority.Movement;
		self._run.Looped = true;
	end
	if self._punchLeft then
		self._punchLeft.Priority = Enum.AnimationPriority.Action;
		self._punchLeft.Looped = false;
	end
	if self._punchRight then
		self._punchRight.Priority = Enum.AnimationPriority.Action;
		self._punchRight.Looped = false;
	end
	if self._skill then
		self._skill.Priority = Enum.AnimationPriority.Action;
		self._skill.Looped = false;
	end

	self:SetState("Idle", 0);

	table.insert(self._conns, humanoid.Running:Connect(function(speed)
		if speed > 0.5 then
			self:SetState("Run", speed);
		else
			self:SetState("Idle", 0);
		end
	end))

	table.insert(self._conns, humanoid.Died:Connect(function()
		self:StopAll();
	end))

	return self
end

function NpcAnimator:SetState(state: string, speed: number)
	if self._state == state then
		if state == "Run" and self._run and self._run.IsPlaying then
			self._run:AdjustSpeed(math.max(speed, 0.1) / BASE_SPEED);
		end
		return
	end

	self._state = state;

	if state == "Run" then
		if self._idle then self._idle:Stop(0.2) end
		if self._run then
			self._run:Play(0.15);
			self._run:AdjustSpeed(math.max(speed, 0.1) / BASE_SPEED);
		end
	else
		if self._run then self._run:Stop(0.2) end
		if self._idle then self._idle:Play(0.2) end
	end
end

function NpcAnimator:Punch()
	local punch = NpcConfig.Punch;

	local left = self._punchLeft;
	local right = self._punchRight;

	local track = nil;

	if punch.Alternate == false then
		track = left or right;
	elseif self._side == 1 then
		track = left or right;
		self._side = 2;
	else
		track = right or left;
		self._side = 1;
	end

	if not track then return false end

	local fade = punch.FadeIn or 0.05;

	if left and left.IsPlaying and left ~= track then
		left:Stop(fade);
	end
	if right and right.IsPlaying and right ~= track then
		right:Stop(fade);
	end

	if track.IsPlaying then
		track:Stop(fade);
	end

	track:Play(fade);

	local sound = self._sound;
	if sound and sound.Parent then
		pcall(function()
			sound:Play();
		end)
	end

	return true
end

function NpcAnimator:PlaySkill()
	local track = self._skill;
	if not track then return false end

	if track.IsPlaying then
		return false
	end

	track:Play(0.1);
	return true
end

function NpcAnimator:SkillLength(): number
	local track = self._skill;
	if not track then return 0 end
	return track.Length or 0
end

function NpcAnimator:StopAll()
	if self._run then self._run:Stop(0.1) end
	if self._idle then self._idle:Stop(0.1) end
	if self._punchLeft then self._punchLeft:Stop(0.1) end
	if self._punchRight then self._punchRight:Stop(0.1) end
	if self._skill then self._skill:Stop(0.1) end
	self._state = nil;
end

function NpcAnimator:Destroy()
	for _, conn in self._conns do
		conn:Disconnect();
	end
	self._conns = {};
	self:StopAll();
	self._run = nil;
	self._idle = nil;
	self._punchLeft = nil;
	self._punchRight = nil;
	self._skill = nil;
	self._sound = nil;
	self._humanoid = nil;
	setmetatable(self, nil);
end

return NpcAnimator;