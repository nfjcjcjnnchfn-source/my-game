local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Punched = {};
local FriendCache = {};

local FRIEND_CACHE_TTL = 60

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local HpAndDmgUtils = ServerUtils:WaitForChild("HealthAndDamage")
local DATA = ServerScriptService:WaitForChild("Data")
local Services = ServerScriptService:WaitForChild("Services")

local HitPlrByChar = require(PunchesUtils:WaitForChild("HitPlrByChar"))
local HitNPCByChar = require(PunchesUtils:WaitForChild("HitNPCByChar"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local MonsterHealthController = require(HpAndDmgUtils:WaitForChild("MonsterHealthController"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))
local DataManager = require(Services:WaitForChild("DataManager"))

Players.PlayerRemoving:Connect(function(plr)
	Punched[plr.UserId] = nil;
	FriendCache[plr.UserId] = nil;
end)

local function GetScaleValue(humanoid: Humanoid, name: string): number
	local value = humanoid:FindFirstChild(name);
	if value and value:IsA("NumberValue") and value.Value > 0 then
		return value.Value
	end
	return 1
end

local function ResolveTarget(part: BasePart, ownerChar: Model): Model?
	local model = part:FindFirstAncestorOfClass("Model");

	while model do
		if model == ownerChar then return nil end
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model");
	end

	return nil
end

local function IsFriend(owner: Player, victimId: number): boolean
	local byOwner = FriendCache[owner.UserId];
	if not byOwner then
		byOwner = {};
		FriendCache[owner.UserId] = byOwner;
	end

	local entry = byOwner[victimId];
	local now = os.clock();

	if entry and (now - entry.t) < FRIEND_CACHE_TTL then
		return entry.v
	end

	local ok, result = pcall(function()
		return owner:IsFriendsWithAsync(victimId);
	end)

	local value = ok and result == true;
	byOwner[victimId] = { t = now, v = value };
	return value
end

return function(Owner: Player)
	if Punched[Owner.UserId] then return end
	Punched[Owner.UserId] = true;
	task.delay(.45, function()
		Punched[Owner.UserId] = nil;
	end)

	local PlrChar = Owner.Character;
	if not PlrChar then return end

	local plr_hp_table = HealthsData[Owner.UserId];
	if not plr_hp_table or plr_hp_table._health <= 0 then return end

	local Humanoid = PlrChar:FindFirstChildOfClass("Humanoid");
	if not Humanoid or Humanoid.Health <= 0 then return end

	local PlrHeightSize = GetScaleValue(Humanoid, "BodyHeightScale");

	local HitSize = Vector3.new(5 * PlrHeightSize, 4 * PlrHeightSize, 5 * PlrHeightSize);

	local PunchHit = Instance.new("Part");
	PunchHit.Name = "PunchHit";
	PunchHit.CanCollide = false;
	PunchHit.CanQuery = true;
	PunchHit.CanTouch = false;
	PunchHit.Anchored = true;
	PunchHit.Transparency = 1;
	PunchHit.Size = HitSize;
	PunchHit.CFrame = PlrChar:GetPivot() * CFrame.new(0, 0, -HitSize.Z / 4);
	PunchHit.Parent = workspace;

	local Overlap = OverlapParams.new();
	Overlap.FilterType = Enum.RaycastFilterType.Exclude;
	Overlap.FilterDescendantsInstances = { PlrChar };

	local PartsIn = workspace:GetPartsInPart(PunchHit, Overlap);
	PunchHit:Destroy();

	local Dmged = {};

	for _, v in PartsIn do
		local CharMdl = ResolveTarget(v, PlrChar);
		if not CharMdl then continue end
		if Dmged[CharMdl] then continue end
		if CharMdl:GetAttribute("CantDmg") then continue end
		if not CharMdl:FindFirstChild("HumanoidRootPart") then continue end

		local victim = Players:GetPlayerFromCharacter(CharMdl);
		local mob_data = nil;

		if not victim then
			mob_data = MonsterHealthController.Get(CharMdl);
		end

		if not victim and not mob_data then continue end
		if plr_hp_table._health <= 0 then break end

		Dmged[CharMdl] = true;

		if victim then
			local p_data = DataManager:GetPlayerData(Owner);
			if p_data and p_data.Settings and not p_data.Settings.AtkFriends then
				if IsFriend(Owner, victim.UserId) then
					continue
				end
			end
		end

		CharMdl:SetAttribute("DmgedBy", Owner.UserId);
		task.delay(0.2, function()
			if CharMdl:GetAttribute("DmgedBy") ~= Owner.UserId then return end
			CharMdl:SetAttribute("DmgedBy", nil);
		end)

		local hit_result = false;
		if victim then
			hit_result = HitPlrByChar(Owner, CharMdl);
		else
			hit_result = HitNPCByChar(Owner, CharMdl);
		end

		if not hit_result then continue end

		local pivot = CharMdl.PrimaryPart
			and CharMdl.PrimaryPart.Position
			or CharMdl:GetPivot().Position;

		if not CharMdl:GetAttribute("unkill") or victim then
			SpawnDmgEffect(Owner, Owner:GetAttribute("Damage") or 1, pivot, CharMdl);
		end

		PlayHitSound(Owner, pivot);
	end
end