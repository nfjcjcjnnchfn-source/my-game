local MonsterHealthController = {};
MonsterHealthController.__index = MonsterHealthController;

MonsterHealthController.List = {};

local RegenStarted = false;

function MonsterHealthController.register(model: Model, Hp: number?, RegenInterval: number?, RegenDivider: number?)
	if not model then return nil end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	local existing = MonsterHealthController.List[humanoid];
	if existing and not existing._destroyed then return existing end

	local self = setmetatable({}, MonsterHealthController);

	self._model = model;
	self._humanoid = humanoid;
	self._max_health = (Hp and Hp > 0) and Hp or 1;
	self._health = self._max_health;
	self._is_dead = false;
	self._destroyed = false;

	self._god_mode = false;
	self._health_time = os.clock();
	self._regen_interval = RegenInterval or 2;
	self._regen_divider = math.max(RegenDivider or 25, 1);

	self._died_event = Instance.new("BindableEvent");
	self.Died = self._died_event.Event;

	MonsterHealthController.List[humanoid] = self;

	self:Update();

	return self;
end

function MonsterHealthController.Get(model: Model)
	if not model then return nil end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	local data = MonsterHealthController.List[humanoid];
	if data and data._destroyed then return nil end
	return data;
end

function MonsterHealthController:Update()
	if self._destroyed then return end

	local humanoid = self._humanoid;
	if not humanoid or not humanoid.Parent then return end
	if self._max_health <= 0 then return end

	local percentage = (self._health / self._max_health) * 100;

	if self._health > 0 and percentage < 1 then
		percentage = 1;
	end

	if humanoid.MaxHealth ~= 100 then
		humanoid.MaxHealth = 100;
	end
	humanoid.Health = math.clamp(percentage, 0, 100);
end

function MonsterHealthController:TakeDamage(damage: number)
	if self._destroyed or self._god_mode or self._is_dead then return false end

	damage = tonumber(damage) or 0;
	if damage ~= damage then return false end
	if damage <= 0 then return false end

	self._health -= damage;
	self._health_time = os.clock();

	if self._health <= 0 then
		self._health = 0;
		self._is_dead = true;

		local humanoid = self._humanoid;
		if humanoid and humanoid.Parent then
			humanoid.MaxHealth = 100;
			humanoid.Health = 0;
		end

		if self._died_event then
			self._died_event:Fire();
		end
		return true
	end

	self:Update();
	return true
end

function MonsterHealthController:IsDead(): boolean
	return self._destroyed or self._is_dead == true
end

function MonsterHealthController:Health()
	if self._destroyed then return end
	self._health = self._max_health;
	self._is_dead = false;
	self._health_time = os.clock();
	self:Update();
end

function MonsterHealthController:Disconnect()
	if self._destroyed then return end
	self._destroyed = true;
	self._is_dead = true;

	if self._humanoid then
		if MonsterHealthController.List[self._humanoid] == self then
			MonsterHealthController.List[self._humanoid] = nil;
		end
		self._humanoid = nil;
	end

	if self._died_event then
		self._died_event:Destroy();
		self._died_event = nil;
	end

	self._model = nil;
	self._health = 0;
end

function MonsterHealthController.StartGlobalRegen()
	if RegenStarted then return end
	RegenStarted = true;

	task.spawn(function()
		while task.wait(1) do
			local now = os.clock();
			local stale = nil;

			for humanoid, data in pairs(MonsterHealthController.List) do
				if data._destroyed or not humanoid.Parent then
					stale = stale or {};
					table.insert(stale, data);
					continue
				end
				if data._is_dead or data._god_mode then continue end
				if data._health >= data._max_health then continue end
				if data._health_time and (now - data._health_time) < data._regen_interval then continue end

				data._health_time = now;

				local step = data._max_health / data._regen_divider;
				data._health = math.min(data._health + step, data._max_health);

				data:Update();
			end

			if stale then
				for _, data in stale do
					data:Disconnect();
				end
			end
		end
	end)
end

return MonsterHealthController;