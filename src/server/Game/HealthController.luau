local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local HealthController = {};
HealthController.__index = HealthController;

local DataFolder = ServerScriptService:WaitForChild("Data")
local HealthData = require(DataFolder:WaitForChild("HealthsData"))

function HealthController.register(plr: Player, Hp: number?)
	local self = setmetatable({}, HealthController);

	self._plr = plr;
	self._max_health = Hp and Hp or 1;
	self._health = Hp and Hp or 1;
	self._is_dead = false;

	self._god_mode = false;
	self._health_time = nil;
	self._characterAddedConnection = nil;
	self._diedConnection = nil;

	self:SetupCharacterListeners();

	HealthData[plr.UserId] = self;

	return self;
end

function HealthController:SetupCharacterListeners()
	if self._characterAddedConnection then
		self._characterAddedConnection:Disconnect();
	end

	self._characterAddedConnection = self._plr.CharacterAdded:Connect(function(char)
		self:OnCharacterAdded(char);
	end)

	if self._plr.Character then
		self:OnCharacterAdded(self._plr.Character);
	end
end

function HealthController:OnCharacterAdded(char)
	if self._diedConnection then
		self._diedConnection:Disconnect();
		self._diedConnection = nil;
	end

	local humanoid = char:FindFirstChild("Humanoid");
	if humanoid then
		self._diedConnection = humanoid.Died:Connect(function()
			self:Died();
		end)

		self:OnSpawn();

		local percentage = math.floor((self._health / self._max_health) * 100);
		humanoid.Health = percentage;
	end
end

function HealthController:TakeDamage(damage: number)
	if self._god_mode then
		return
	end

	if self._is_dead then
		return
	end

	self._health -= damage;

	local char = self._plr.Character;
	if char then
		local humanoid = char:FindFirstChild("Humanoid");
		if humanoid and humanoid.Health > 0 then
			local percentage = math.floor((self._health / self._max_health) * 100);
			humanoid.Health = percentage;
		end
	end

	if self._health <= 0 then
		self._health = 0;
		self._is_dead = true;
		local char = self._plr.Character;
		if char then
			local humanoid = char:FindFirstChild("Humanoid");
			if humanoid then
				humanoid.Health = 0;
			end
		end
	end
end

function HealthController:Update()
	local percentage = math.floor((self._health / self._max_health) * 100);
	local char = self._plr.Character
	if char then
		local humanoid = char:FindFirstChild("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = percentage;
		end
	end
end

function HealthController:InitAutoHealth()
	task.spawn(function()
		while task.wait(1) do
			if not self._plr or not self._plr:IsDescendantOf(Players) then
				break
			end
			if self._is_dead then
				continue
			end
			if self._health < self._max_health then
				if not self._health_time or self._health_time <= os.time() - 3 then
					self._health_time = os.time();
					local health_per_step = self._max_health / 10;
					if self._health + health_per_step < self._max_health then
						self._health += health_per_step;
					else
						self._health = self._max_health;
					end
					local percentage = math.floor((self._health / self._max_health) * 100);
					local char = self._plr.Character
					if char then
						local humanoid = char:FindFirstChild("Humanoid")
						if humanoid and humanoid.Health > 0 then
							humanoid.Health = percentage;
						end
					end
				end
			end
		end
	end)
end

function HealthController:Health()
	self._health = self._max_health;
	self._is_dead = false;
	self._health_time = nil;
	local char = self._plr.Character
	if char then
		local humanoid = char:FindFirstChild("Humanoid")
		if humanoid and humanoid.Health > 0 then
			local percentage = math.floor((self._health / self._max_health) * 100);
			humanoid.Health = percentage;
		end
	end
end

function HealthController:Died()
	self._is_dead = true;
	self._health = 0;
end

function HealthController:OnSpawn()
	if self._is_dead then
		self:Health();
	else
		local char = self._plr.Character
		if char then
			local humanoid = char:FindFirstChild("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local percentage = math.floor((self._health / self._max_health) * 100);
				humanoid.Health = percentage;
			end
		end
	end
end

function HealthController:Disconnect()
	if self._characterAddedConnection then
		self._characterAddedConnection:Disconnect();
	end
	if self._diedConnection then
		self._diedConnection:Disconnect();
	end
	self._plr = nil;
	self._max_health = nil;
	self._health = nil;
	self._is_dead = nil;
	self._god_mode = false;
	self._health_time = nil;
	self._characterAddedConnection = nil;
	self._diedConnection = nil;
	setmetatable(self, nil)
end

return HealthController;