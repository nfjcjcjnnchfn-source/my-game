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

local SYNC_INTERVAL = 0.2

local Started = false
local States = {}
local Display = {}

local function SafeNumber(value: any): number
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge or number < 0 then
		return 0
	end
	return number
end

local function GetState(userId: number)
	local state = States[userId]
	if not state then
		state = { Muscle = -1, Kills = -1, Stage = -1, Fame = "", RankMuscle = -1, TitleKey = "", RankBusy = false }
		States[userId] = state
	end
	return state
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

local function PushRank(plr: Player, state, reached: number)
	if state.RankBusy then
		return
	end
	state.RankBusy = true

	task.spawn(function()
		DataManager:UpdatePlayerData(plr, function(dt)
			if SafeNumber(dt.Stats.BestRank) < reached then
				dt.Stats.BestRank = reached
			end
		end)

		if plr.Parent then
			Remote:FireClient(plr, "RankUpMuscle")
		end

		state.RankBusy = false
	end)
end

local function RefreshRank(plr: Player, data, state)
	local stats = data.Stats
	local settings = data.Settings

	local rank = GetRank(SafeNumber(stats.TotalMuscle))
	local fame = GetFame(SafeNumber(stats.CurrentFame))

	local reached = SafeNumber(rank.Muscle)
	if reached > SafeNumber(stats.BestRank) and reached > state.RankMuscle then
		state.RankMuscle = reached
		PushRank(plr, state, reached)
	end

	local key = table.concat({
		tostring(rank.Name),
		tostring(fame.Title),
		tostring(math.floor(SafeNumber(stats.Reborns))),
		tostring(settings and settings.Conceal),
		tostring(settings and settings.RankReveal),
		tostring(SafeNumber(settings and settings.ConcealPower)),
	}, "|")

	if state.TitleKey ~= key then
		state.TitleKey = key
		Title:Refresh(plr)
	end

	return fame.Title
end

local function SyncPlayer(plr: Player, force: boolean?)
	if not plr or not plr.Parent then
		return
	end

	local data = DataManager:GetPlayerData(plr)
	if not data or type(data.Stats) ~= "table" then
		return
	end

	local state = GetState(plr.UserId)
	local equipments = data.Equipments

	local muscle = ResolveMuscle(data)
	local kills = math.floor(SafeNumber(data.Stats.KillStreak))
	local stage = math.floor(SafeNumber(type(equipments) == "table" and equipments.CurrentStage or 0))
	local fameTitle = RefreshRank(plr, data, state)

	if not force
		and state.Muscle == muscle
		and state.Kills == kills
		and state.Stage == stage
		and state.Fame == fameTitle
		and plr:FindFirstChild("leaderstats")
	then
		return
	end

	state.Muscle = muscle
	state.Kills = kills
	state.Stage = stage
	state.Fame = fameTitle

	Display["Muscle"] = muscle
	Display["Kill Streak"] = kills
	Display["Fame"] = fameTitle
	Display["Stage"] = stage

	CreateLeaderstats(plr, Display)
end

function StatsSync.Push(plr: Player)
	pcall(SyncPlayer, plr, true)
end

function StatsSync.Reset(plr: Player)
	if not plr then
		return
	end
	local state = States[plr.UserId]
	if state then
		state.TitleKey = ""
	end
end

function StatsSync.Clear(plr: Player)
	if not plr then
		return
	end
	States[plr.UserId] = nil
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
				pcall(SyncPlayer, plr, false)
			end
		end
	end)

	PlayersService.PlayerRemoving:Connect(function(plr)
		StatsSync.Clear(plr)
	end)
end

return StatsSync;