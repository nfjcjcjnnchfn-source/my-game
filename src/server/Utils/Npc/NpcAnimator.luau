local NpcAnimator = {};
NpcAnimator.__index = NpcAnimator;


local ANIM_IDS = {
	Idle = "rbxassetid://507766666",
	Run  = "rbxassetid://507767714",
};

local BASE_SPEED = 16



local function ResolveAnimation(name: string, fallbackId: string)
	local provided = script:FindFirstChild(name);
	if provided and provided:IsA("Animation") and provided.AnimationId ~= "" then
		return provided.AnimationId
	end
	return fallbackId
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

	warn(("[NpcAnimator] Failed to load %s (%s)"):format(name, tostring(id)));
	return nil
end

function NpcAnimator.new(model: Model, humanoid: Humanoid)
	local self = setmetatable({}, NpcAnimator);

	local animator = humanoid:FindFirstChildOfClass("Animator");
	if not animator then
		animator = Instance.new("Animator");
		animator.Parent = humanoid;
	end

	self._humanoid = humanoid;
	self._idle = LoadTrack(animator, ResolveAnimation("Idle", ANIM_IDS.Idle), "NpcIdle");
	self._run = LoadTrack(animator, ResolveAnimation("Run", ANIM_IDS.Run), "NpcRun");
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

function NpcAnimator:StopAll()
	if self._run then self._run:Stop(0.1) end
	if self._idle then self._idle:Stop(0.1) end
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
	self._humanoid = nil;
	setmetatable(self, nil);
end

return NpcAnimator;