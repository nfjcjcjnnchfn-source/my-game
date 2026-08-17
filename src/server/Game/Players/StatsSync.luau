local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PlayersService = game:GetService("Players")

local StatsSync = {};

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")

local DataManager = require(Services:WaitForChild("DataManager"))
local GetRank = require(Utils:WaitForChild("GetRank"))
local GetFame = require(Utils:WaitForChild("GetFame"))
local Title = require(Utils:WaitForChild("Title"))
local CreateLeaderstats = require(script.Parent:WaitForChild("CreateLeaderstats"))

local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

local SYNC_INTERVAL = 0.1

local Started = false
local LastRank = {}
local LastTitleKey = {}

local function SafeNumber(value: any): number
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge or number < 0 then
		return 0
	end
	return number
end

local function ResolveMuscle(data): number
	local muscle = SafeNumber(data.Stats.CurrentMuscle)

	local settings = data.Settings
	if type(settings) == "table" and settings.Conceal == true then
		local hidden = SafeNumber(settings.ConcealPower)
		if hidden < muscle then
			muscle = hidden
		end
	end

	return muscle
end

local function RefreshRank(plr: Player, data)
	local stats = data.Stats
	local total = SafeNumber(stats.TotalMuscle)
	local rank = GetRank(total)

	local reached = SafeNumber(rank.Muscle)
	local best = SafeNumber(stats.BestRank)
	local pushed = LastRank[plr.UserId] or 0

	if reached > best and reached > pushed then
		LastRank[plr.UserId] = reached
		DataManager:UpdatePlayerData(plr, function(dt)
			if SafeNumber(dt.Stats.BestRank) < reached then
				dt.Stats.BestRank = reached
			end
		end)
		Remote:FireClient(plr, "RankUpMuscle")
	end

	local fame = GetFame(SafeNumber(stats.CurrentFame))
	local settings = data.Settings
	local key = table.concat({
		tostring(rank.Name),
		tostring(fame.Title),
		tostring(SafeNumber(stats.Reborns)),
		tostring(settings and settings.Conceal),
		tostring(settings and settings.RankReveal),
		tostring(SafeNumber(settings and settings.ConcealPower)),
	}, "|")

	if LastTitleKey[plr.UserId] ~= key then
		LastTitleKey[plr.UserId] = key
		Title:Refresh(plr)
	end
end

local function SyncPlayer(plr: Player)
	if not plr or not plr.Parent then
		return
	end

	local data = DataManager:GetPlayerData(plr)
	if not data or type(data.leaderstats) ~= "table" or type(data.Stats) ~= "table" then
		return
	end

	data.leaderstats.Muscle = ResolveMuscle(data)

	CreateLeaderstats(plr, data.leaderstats)
	RefreshRank(plr, data)
end

function StatsSync.Push(plr: Player)
	pcall(SyncPlayer, plr)
end

function StatsSync.Reset(plr: Player)
	if not plr then
		return
	end
	LastTitleKey[plr.UserId] = nil
end

function StatsSync.Clear(plr: Player)
	if not plr then
		return
	end
	LastRank[plr.UserId] = nil
	LastTitleKey[plr.UserId] = nil
end

function StatsSync.Start()
	if Started then
		return
	end
	Started = true

	local accumulated = 0

	RunService.Heartbeat:Connect(function(delta)
		accumulated += delta
		if accumulated < SYNC_INTERVAL then
			return
		end
		accumulated = 0

		for _, plr in PlayersService:GetPlayers() do
			if plr:GetAttribute("DataLoaded") == true then
				pcall(SyncPlayer, plr)
			end
		end
	end)

	PlayersService.PlayerRemoving:Connect(function(plr)
		StatsSync.Clear(plr)
	end)
end

return StatsSync;