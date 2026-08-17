local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local ServerUtils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = ServerUtils:WaitForChild("Punches")
local DATA = ServerScriptService:WaitForChild("Data")
local Services = ServerScriptService:WaitForChild("Services")

local GiveRewards = require(PunchesUtils:WaitForChild("GiveRewards"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))
local DataManager = require(Services:WaitForChild("DataManager"))

local FRIEND_CACHE_TTL = 60
local PROTECTION_KEYS = { "PvpProtection", "PvPProtection", "CantBeKilled", "NoPvp", "SafeMode" }

local FriendCache = {};

Players.PlayerRemoving:Connect(function(plr)
	FriendCache[plr.UserId] = nil
	for _, byOwner in pairs(FriendCache) do
		byOwner[plr.UserId] = nil
	end
end)

local function GetFlag(settings, key, default)
	if type(settings) ~= "table" then
		return default
	end
	local value = settings[key]
	if value == nil then
		return default
	end
	return value == true
end

local function IsProtected(data)
	if not data or type(data.Settings) ~= "table" then
		return false
	end

	local settings = data.Settings

	for _, key in PROTECTION_KEYS do
		if settings[key] == true then
			return true
		end
	end

	if settings.CanBeKilled == false then
		return true
	end

	return false
end

local function AllowsFight(data, otherFame, areFriends)
	if not data or type(data.Settings) ~= "table" then
		return true
	end

	local settings = data.Settings

	if areFriends and not GetFlag(settings, "AtkFriends", true) then
		return false
	end

	if otherFame >= 0 then
		return GetFlag(settings, "AtkGood", true)
	end

	return GetFlag(settings, "AtkBad", true)
end

local function AreFriends(owner: Player, otherId: number): boolean
	local byOwner = FriendCache[owner.UserId]
	if not byOwner then
		byOwner = {}
		FriendCache[owner.UserId] = byOwner
	end

	local entry = byOwner[otherId]
	local now = os.clock()

	if entry and (now - entry.t) < FRIEND_CACHE_TTL then
		return entry.v
	end

	local ok, result = pcall(function()
		return owner:IsFriendsWithAsync(otherId)
	end)

	local value = ok and result == true
	byOwner[otherId] = { t = now, v = value }
	return value
end

return function (plr: Player, CharMdl: Model)
	if not plr or not CharMdl or not CharMdl.Parent then
		return false
	end

	local NextPlayer = Players:GetPlayerFromCharacter(CharMdl)
	if not NextPlayer or NextPlayer == plr then
		return false
	end

	local PlrChar = plr.Character
	if not PlrChar or not PlrChar.Parent then
		return false
	end

	if CharMdl:GetAttribute("CantDmg") or CharMdl:GetAttribute("unkill") then
		return false
	end

	if CharMdl:FindFirstChildOfClass("ForceField") or PlrChar:FindFirstChildOfClass("ForceField") then
		return false
	end

	local PlrHumanoid = PlrChar:FindFirstChildOfClass("Humanoid")
	local NextPlrHumanoid = CharMdl:FindFirstChildOfClass("Humanoid")
	if not PlrHumanoid or not NextPlrHumanoid then
		return false
	end
	if PlrHumanoid.Health <= 0 or NextPlrHumanoid.Health <= 0 then
		return false
	end

	local killerhpdata = HealthsData[plr.UserId]
	local PlrHpData = HealthsData[NextPlayer.UserId]
	if not PlrHpData or not killerhpdata then
		return false
	end
	if PlrHpData._health <= 0 or killerhpdata._health <= 0 then
		return false
	end
	if PlrHpData._god_mode or PlrHpData._is_dead then
		return false
	end

	local KillerData = DataManager:GetPlayerData(plr)
	local VictimData = DataManager:GetPlayerData(NextPlayer)

	if not KillerData or not VictimData then
		return false
	end

	if IsProtected(VictimData) or IsProtected(KillerData) then
		return false
	end

	local areFriends = false
	if not GetFlag(KillerData.Settings, "AtkFriends", true) or not GetFlag(VictimData.Settings, "AtkFriends", true) then
		areFriends = AreFriends(plr, NextPlayer.UserId)
	end

	local KillerFame = tonumber(KillerData.Stats and KillerData.Stats.CurrentFame) or 0
	local VictimFame = tonumber(VictimData.Stats and VictimData.Stats.CurrentFame) or 0

	if not AllowsFight(KillerData, VictimFame, areFriends) then
		return false
	end

	if not AllowsFight(VictimData, KillerFame, areFriends) then
		return false
	end

	local PlrDamage = tonumber(plr:GetAttribute("Damage")) or 1
	if PlrDamage <= 0 then
		return false
	end

	PlrHpData:TakeDamage(PlrDamage)

	if PlrHpData._health <= 0 then
		return GiveRewards(plr, NextPlayer)
	end

	return true
end