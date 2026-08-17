local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Stomped = {};

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local HpAndDmgUtils = ServerUtils:WaitForChild("HealthAndDamage")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local NpcUtils = ServerUtils:WaitForChild("Npc")
local DATA = ServerScriptService:WaitForChild("Data")

local MonsterHealthController = require(HpAndDmgUtils:WaitForChild("MonsterHealthController"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local HitPlrByChar = require(PunchesUtils:WaitForChild("HitPlrByChar"))
local HitNPCByChar = require(PunchesUtils:WaitForChild("HitNPCByChar"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))
local PlayHitSound = require(PunchesUtils:WaitForChild("PlayHitSound"))
local CreateGroundEffect = require(script.Parent:WaitForChild("CreateGroundEffect"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))

local STOMP_COOLDOWN = .68
local STOMP_DELAY = .7

Players.PlayerRemoving:Connect(function(plr)
	Stomped[plr.UserId] = nil
end)

local function GetScaleValue(humanoid: Humanoid, name: string): number
	local value = humanoid:FindFirstChild(name)
	if value and value:IsA("NumberValue") and value.Value > 0 then
		return value.Value
	end
	return 1
end

local function FlatDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt((dx * dx) + (dz * dz))
end

local function ResolveTarget(part: BasePart, ownerChar: Model): Model?
	local model = part:FindFirstAncestorOfClass("Model")

	while model do
		if model == ownerChar then return nil end
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end

	return nil
end

local function CanHitNpc(model: Model): boolean
	if not model.Parent then return false end
	if model:GetAttribute("CantDmg") then return false end
	if model:GetAttribute("unkill") then return false end

	local hpData = MonsterHealthController.Get(model)
	if not hpData or hpData:IsDead() then return false end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false end

	return true
end

local function CollectNpcTargets(center: Vector3, reach: number, scale: number, found, list)
	local folder = workspace:FindFirstChild("NPC")
	if not folder then return end

	local stomp = NpcConfig.Stomp
	local up = center.Y + (stomp.UpReach * scale)
	local down = center.Y - (stomp.DownReach * scale)

	for _, model in folder:GetChildren() do
		if #list >= stomp.MaxTargets then break end
		if not model:IsA("Model") then continue end
		if found[model] then continue end
		if not CanHitNpc(model) then continue end

		local bbCF, bbSize = model:GetBoundingBox()
		local npcRadius = math.max(math.max(bbSize.X, bbSize.Z) / 2, stomp.MinVictimRadius)

		if FlatDistance(bbCF.Position, center) > (reach + npcRadius) then continue end

		local bottom = bbCF.Position.Y - (bbSize.Y / 2)
		local top = bbCF.Position.Y + (bbSize.Y / 2)

		if top < down or bottom > up then continue end

		found[model] = true
		table.insert(list, model)
	end
end

return function(Owner: Player)
	if Stomped[Owner.UserId] then return end
	Stomped[Owner.UserId] = true
	task.delay(STOMP_COOLDOWN, function()
		Stomped[Owner.UserId] = nil
	end)

	local PlrChar = Owner.Character
	if not PlrChar then return end

	local ownerHp = HealthsData[Owner.UserId]
	if not ownerHp or ownerHp._health <= 0 then return end

	local Humanoid = PlrChar:FindFirstChildOfClass("Humanoid")
	if not Humanoid or Humanoid.Health <= 0 then return end

	local PlrHeightSize = GetScaleValue(Humanoid, "BodyHeightScale")
	local HitSize = Vector3.new(5 * PlrHeightSize, 4 * PlrHeightSize, 5 * PlrHeightSize)

	local pivot = PlrChar:GetPivot()
	local footCF = pivot * CFrame.new(0, -1 * PlrHeightSize, 0)

	local PunchHit = Instance.new("Part")
	PunchHit.Name = "PunchHit"
	PunchHit.CanCollide = false
	PunchHit.CanQuery = true
	PunchHit.CanTouch = false
	PunchHit.Anchored = true
	PunchHit.Transparency = 1
	PunchHit.Size = HitSize
	PunchHit.CFrame = footCF
	PunchHit.Parent = workspace

	local Overlap = OverlapParams.new()
	Overlap.FilterType = Enum.RaycastFilterType.Exclude
	Overlap.FilterDescendantsInstances = { PlrChar }

	local PartsIn = workspace:GetPartsInPart(PunchHit, Overlap)
	PunchHit:Destroy()

	local Found = {};
	local Targets = {};
	local NpcTargets = {};

	for _, v in PartsIn do
		local CharMdl = ResolveTarget(v, PlrChar)
		if not CharMdl then continue end
		if Found[CharMdl] then continue end
		if CharMdl:GetAttribute("CantDmg") then continue end
		if not CharMdl:FindFirstChild("HumanoidRootPart") then continue end

		local victimHumanoid = CharMdl:FindFirstChildOfClass("Humanoid")
		if not victimHumanoid or victimHumanoid.Health <= 0 then continue end

		local victim = Players:GetPlayerFromCharacter(CharMdl)

		if victim then
			Found[CharMdl] = true
			table.insert(Targets, CharMdl)

			CharMdl:SetAttribute("DmgedBy", Owner.UserId)
			task.delay(0.2, function()
				if CharMdl:GetAttribute("DmgedBy") ~= Owner.UserId then
					return
				end
				CharMdl:SetAttribute("DmgedBy", nil)
			end)
		elseif CanHitNpc(CharMdl) then
			Found[CharMdl] = true
			table.insert(NpcTargets, CharMdl)
		end
	end

	CollectNpcTargets(
		footCF.Position,
		NpcConfig.GetStompReach(PlrHeightSize),
		PlrHeightSize,
		Found,
		NpcTargets
	)

	task.delay(STOMP_DELAY, function()
		if not Owner:IsDescendantOf(Players) then return end

		local char = Owner.Character
		if char then
			pcall(function()
				CreateGroundEffect(char)
			end)
		end

		local hpData = HealthsData[Owner.UserId]
		if not hpData or hpData._health <= 0 then return end

		local damage = Owner:GetAttribute("Damage") or 1

		for _, CharMdl in Targets do
			if not CharMdl.Parent then continue end

			local hit_result = HitPlrByChar(Owner, CharMdl)
			if not hit_result then continue end

			local position = CharMdl.PrimaryPart
				and CharMdl.PrimaryPart.Position
				or CharMdl:GetPivot().Position

			SpawnDmgEffect(Owner, damage, position, CharMdl)
		end

		for _, CharMdl in NpcTargets do
			if not CanHitNpc(CharMdl) then continue end

			local ok, hit_result = pcall(HitNPCByChar, Owner, CharMdl)
			if not ok or not hit_result then continue end

			local position = CharMdl.PrimaryPart
				and CharMdl.PrimaryPart.Position
				or CharMdl:GetPivot().Position

			SpawnDmgEffect(Owner, damage, position, CharMdl)
			PlayHitSound(Owner, position)
		end
	end)
end