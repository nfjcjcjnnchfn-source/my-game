local ServerScriptService = game:GetService("ServerScriptService")

local Punched = {};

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

return function(Owner: Player)
	if Punched[Owner.UserId] then return end
	Punched[Owner.UserId] = true
	task.delay(.45, function()
		Punched[Owner.UserId] = nil
	end)
	local PlrChar = Owner.Character
	local plr_hp_table = HealthsData[Owner.UserId]
	if PlrChar and plr_hp_table then
		local Humanoid = PlrChar:WaitForChild("Humanoid")
		if Humanoid and plr_hp_table._health > 0 then
			local PlrHitSizePropoties = {5, 4, 5};
			local PlrHeightSize = Humanoid:WaitForChild("BodyHeightScale").Value or 1
			PlrHitSizePropoties[1] *= PlrHeightSize
			PlrHitSizePropoties[2] *= PlrHeightSize
			PlrHitSizePropoties[3] *= PlrHeightSize
			local PunchHit = Instance.new("Part")
			PunchHit.Name = "PunchHit"
			PunchHit.CanCollide = false
			PunchHit.CanQuery = true
			PunchHit.CanTouch = true
			PunchHit.Anchored = true
			PunchHit.Transparency = 1
			PunchHit.Size = Vector3.new(PlrHitSizePropoties[1], PlrHitSizePropoties[2], PlrHitSizePropoties[3])
			PunchHit.CFrame = PlrChar:GetPivot() * CFrame.new(0, 0, -PlrHitSizePropoties[3]/4)
			PunchHit.Parent = workspace
			local Overlap = OverlapParams.new()
			Overlap.FilterType = Enum.RaycastFilterType.Exclude
			Overlap.FilterDescendantsInstances = {PlrChar}
			local PartsIn = workspace:GetPartsInPart(PunchHit, Overlap)
			local Dmged = {};
			PunchHit:Destroy()
			for i, v in pairs(PartsIn) do
				local CharMdl = v.Parent
				if Dmged[CharMdl] then
					continue
				end
				if CharMdl and CharMdl:FindFirstChild("HumanoidRootPart") and not CharMdl:GetAttribute("CantDmg") then
					local victim_hp_table = {}
					local victim = game.Players:GetPlayerFromCharacter(CharMdl)
					if victim then
						victim_hp_table = HealthsData[victim.UserId]
					end

					local mob_data = nil
					if not victim then
						mob_data = MonsterHealthController.Get(CharMdl)
					end

					if (victim or mob_data) and plr_hp_table._health > 0 then
						if CharMdl and CharMdl.PrimaryPart then
							Dmged[CharMdl] = CharMdl.PrimaryPart.Position
						end
						CharMdl:SetAttribute("DmgedBy", Owner.UserId)
						task.delay(0.2, function()
							if CharMdl:GetAttribute("DmgedBy") ~= Owner.UserId then
								return
							end
							CharMdl:SetAttribute("DmgedBy", nil)
						end)
						local p = victim
						local p_data = DataManager:GetPlayerData(Owner)
						if p and p_data and not p_data.Settings.AtkFriends then
							if Owner:IsFriendsWithAsync(p.UserId) then
								continue
							end
						end

						local hit_result = false
						if p then
							hit_result = HitPlrByChar(Owner, CharMdl)
						else
							hit_result = HitNPCByChar(Owner, CharMdl)
						end

						if hit_result then
							if not CharMdl:GetAttribute("unkill") or p then
								SpawnDmgEffect(Owner, Owner:GetAttribute("Damage") or 1, CharMdl.PrimaryPart.Position, CharMdl)
							end
							PlayHitSound(Owner, CharMdl.PrimaryPart and CharMdl.PrimaryPart.Position or nil)
						end
					end
				end
			end
		end
	end
end