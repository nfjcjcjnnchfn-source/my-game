local MonsterHealthController = {};
MonsterHealthController.__index = MonsterHealthController;


MonsterHealthController.List = {};

local RegenStarted = false;

function MonsterHealthController.register(model: Model, Hp: number?, RegenInterval: number?, RegenDivider: number?)
	if not model then return nil end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	local existing = MonsterHealthController.List[humanoid];
	if existing then return existing end

	local self = setmetatable({}, MonsterHealthController);

	self._model = model;
	self._humanoid = humanoid;
	self._max_health = Hp and Hp or 1;
	self._health = Hp and Hp or 1;
	self._is_dead = false;

	self._god_mode = false;
	self._health_time = os.clock();
	self._regen_interval = RegenInterval or 2;
	self._regen_divider = RegenDivider or 25;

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
	return MonsterHealthController.List[humanoid];
end

function MonsterHealthController:Update()
	local humanoid = self._humanoid;
	if not humanoid or not humanoid.Parent then return end
	if self._max_health <= 0 then return end

	local percentage = (self._health / self._max_health) * 100;


	if self._health > 0 and percentage < 1 then
		percentage = 1;
	end

	humanoid.MaxHealth = 100;
	humanoid.Health = math.clamp(percentage, 0, 100);
end

function MonsterHealthController:TakeDamage(damage: number)
	if self._god_mode or self._is_dead then return false end

	damage = tonumber(damage) or 0;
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

		self._died_event:Fire();
		return true
	end

	self:Update();
	return true
end

function MonsterHealthController:Health()
	self._health = self._max_health;
	self._is_dead = false;
	self._health_time = os.clock();
	self:Update();
end

function MonsterHealthController:Disconnect()
	if self._humanoid then
		MonsterHealthController.List[self._humanoid] = nil;
	end
	if self._died_event then
		self._died_event:Destroy();
		self._died_event = nil;
	end
	self._model = nil;
	self._humanoid = nil;
	self._health = nil;
	self._max_health = nil;
	self._is_dead = true;
	setmetatable(self, nil);
end



function MonsterHealthController.StartGlobalRegen()
	if RegenStarted then return end
	RegenStarted = true;

	task.spawn(function()
		while task.wait(1) do
			local now = os.clock();

			for humanoid, data in pairs(MonsterHealthController.List) do
				if not humanoid.Parent then
					data:Disconnect();
					continue
				end
				if data._is_dead or data._god_mode then
					continue
				end
				if data._health >= data._max_health then
					continue
				end
				if data._health_time and (now - data._health_time) < data._regen_interval then
					continue
				end

				data._health_time = now;

				local health_per_step = data._max_health / data._regen_divider;
				if data._health + health_per_step < data._max_health then
					data._health += health_per_step;
				else
					data._health = data._max_health;
				end

				data:Update();
			end
		end
	end)
end

return MonsterHealthController;