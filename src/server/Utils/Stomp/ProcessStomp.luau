local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Stomped = {};

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local DATA = ServerScriptService:WaitForChild("Data")

local HitPlrByChar = require(PunchesUtils:WaitForChild("HitPlrByChar"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))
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

	local PunchHit = Instance.new("Part")
	PunchHit.Name = "PunchHit"
	PunchHit.CanCollide = false
	PunchHit.CanQuery = true
	PunchHit.CanTouch = false
	PunchHit.Anchored = true
	PunchHit.Transparency = 1
	PunchHit.Size = HitSize
	PunchHit.CFrame = PlrChar:GetPivot() * CFrame.new(0, -1 * PlrHeightSize, 0)
	PunchHit.Parent = workspace

	local Overlap = OverlapParams.new()
	Overlap.FilterType = Enum.RaycastFilterType.Exclude
	Overlap.FilterDescendantsInstances = { PlrChar }

	local PartsIn = workspace:GetPartsInPart(PunchHit, Overlap)
	PunchHit:Destroy()

	local Found = {};
	local Targets = {};

	for _, v in PartsIn do
		local CharMdl = ResolveTarget(v, PlrChar)
		if not CharMdl then continue end
		if Found[CharMdl] then continue end
		if CharMdl:GetAttribute("CantDmg") then continue end
		if not CharMdl:FindFirstChild("HumanoidRootPart") then continue end

		local victim = Players:GetPlayerFromCharacter(CharMdl)
		if not victim then continue end

		local victimHumanoid = CharMdl:FindFirstChildOfClass("Humanoid")
		if not victimHumanoid or victimHumanoid.Health <= 0 then continue end

		Found[CharMdl] = true
		table.insert(Targets, CharMdl)

		CharMdl:SetAttribute("DmgedBy", Owner.UserId)
		task.delay(0.2, function()
			if CharMdl:GetAttribute("DmgedBy") ~= Owner.UserId then
				return
			end
			CharMdl:SetAttribute("DmgedBy", nil)
		end)
	end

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

		for _, CharMdl in Targets do
			if not CharMdl.Parent then continue end

			local hit_result = HitPlrByChar(Owner, CharMdl)
			if not hit_result then continue end

			local pivot = CharMdl.PrimaryPart
				and CharMdl.PrimaryPart.Position
				or CharMdl:GetPivot().Position

			SpawnDmgEffect(Owner, Owner:GetAttribute("Damage") or 1, pivot, CharMdl)
		end
	end)
end