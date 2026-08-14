local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Punched = {};

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local Services = ServerScriptService:WaitForChild("Services")

local HitPlrByChar = require(PunchesUtils:WaitForChild("HitPlrByChar"))
local SpawnDmgEffect = require(PunchesUtils:WaitForChild("SpawnDmgEffect"))
local CreateGroundEffect = require(script.Parent:WaitForChild("CreateGroundEffect"))
local DataManager = require(Services:WaitForChild("DataManager"))

return function(Owner: Player)
	if Punched[Owner.UserId] then return end
	Punched[Owner.UserId] = true
	task.delay(.68, function()
		Punched[Owner.UserId] = nil
	end)
	local PlrChar = Owner.Character
	if PlrChar then
		local Humanoid = PlrChar:WaitForChild("Humanoid")
		if Humanoid and Humanoid.Health > 0 then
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
			PunchHit.CFrame = PlrChar:GetPivot() * CFrame.new(0, -1*PlrHeightSize, 0)
			PunchHit.Parent = workspace
			local Overlap = OverlapParams.new()
			Overlap.FilterType = Enum.RaycastFilterType.Exclude
			Overlap.FilterDescendantsInstances = {PlrChar}
			local PartsIn = workspace:GetPartsInPart(PunchHit, Overlap)
			local Dmged = {};
			PunchHit:Destroy()
			local cached_plrs = {};
			for i, v in pairs(PartsIn) do
				local CharMdl = v.Parent
				if Dmged[CharMdl] then
					continue
				end
				if CharMdl and CharMdl:FindFirstChild("Humanoid") and CharMdl:FindFirstChild("HumanoidRootPart") and not CharMdl:GetAttribute("CantDmg") then
					if CharMdl.Humanoid.Health > 0 then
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
					end
					if game.Players:GetPlayerFromCharacter(CharMdl) then
						table.insert(cached_plrs, CharMdl)
					else
						--HitNPCByChar(plr, CharMdl)
					end
				end
			end
			task.delay(.7, function()
				CreateGroundEffect(PlrChar)
				for _, CharMdl in cached_plrs do
					local hit_result = HitPlrByChar(Owner, CharMdl)
					local p = game.Players:GetPlayerFromCharacter(CharMdl)
					if not CharMdl:GetAttribute("unkill") or p then
						local p_data = DataManager:GetPlayerData(Owner)
						if not p_data.Settings.AtkFriends then
							if Owner:IsFriendsWithAsync(p.UserId) then
								return
							end
						end
						SpawnDmgEffect(Owner, Owner:GetAttribute("Damage") or 1, CharMdl.PrimaryPart.Position, CharMdl)
					end
				end
			end)
		end
	end
end