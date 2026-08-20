
local RaceAdmin = {}

local Players           = game:GetService("Players")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RaceConfig = require(ReplicatedStorage:WaitForChild("RaceConfig"))
local RaceUtil   = require(ReplicatedStorage:WaitForChild("RaceUtil"))

RaceAdmin.COMMANDS = {

	FORCE_START = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.INTERMISSION] = true },
		Description = "Skip intermission and begin gate selection immediately.",
	},

	FORCE_END = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Immediately end the race and display results.",
	},

	CANCEL_RACE = {
		MinPerm     = RaceConfig.PERMISSIONS.ADMIN,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Cancel the race without results (admin only).",
	},

	FORCE_GATE_DROP = {
		MinPerm     = RaceConfig.PERMISSIONS.ADMIN,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.COUNTDOWN] = true },
		Description = "Skip the countdown and drop gates immediately (admin only).",
	},

	KICK_RACER = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Remove a specific racer from the race (DNF if racing).",
	},

	PAUSE = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.RACING] = true },
		Description = "Pause the race and lock all racer controls.",
	},

	RESUME = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Resume a paused race.",
	},

	RESTART = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Cancel and restart the race from intermission.",
	},

	CHANGE_LAPS = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.INTERMISSION] = true },
		Description = "Change the lap count before the race starts.",
	},

	CHANGE_TRACK = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.INTERMISSION] = true },
		Description = "Switch to a different track before the race starts.",
	},

	CHANGE_RACER_LIMIT = {
		MinPerm     = RaceConfig.PERMISSIONS.HOST,
		NeedRace    = true,
		ValidPhases = { [RaceConfig.PHASE.INTERMISSION] = true },
		Description = "Change the maximum number of racers allowed.",
	},

	CREATE_RACE = {
		MinPerm     = RaceConfig.PERMISSIONS.ADMIN,
		NeedRace    = false,
		ValidPhases = nil,
		Description = "Create a new server-hosted race on the first enabled track.",
	},

	TELEPORT_TO_CHECKPOINT = {
		MinPerm     = RaceConfig.PERMISSIONS.ADMIN,
		NeedRace    = true,
		ValidPhases = nil,
		Description = "Teleport yourself to a specific checkpoint (debug tool).",
	},

	GET_LOG = {
		MinPerm     = RaceConfig.PERMISSIONS.ADMIN,
		NeedRace    = false,
		ValidPhases = nil,
		Description = "Retrieve the recent admin command log.",
	},
}

local commandLog      = {}
local MAX_LOG_ENTRIES = 200

local function AppendToLog(entry)
	commandLog[#commandLog + 1] = entry
	while #commandLog > MAX_LOG_ENTRIES do
		table.remove(commandLog, 1)
	end
end

function RaceAdmin.LogCommand(player, command, data, result)
	local entry = {
		Timestamp    = os.time(),
		DateTime     = os.date("%Y-%m-%d %H:%M:%S"),
		AdminUserId  = player.UserId,
		AdminName    = player.Name,
		Command      = command,
		RaceId       = data and data.RaceId or nil,
		TargetUserId = data and data.TargetUserId or nil,
		TargetName   = nil,
		Result       = result or "OK",
	}

	if entry.TargetUserId then
		local targetPlayer = Players:GetPlayerByUserId(entry.TargetUserId)
		entry.TargetName = targetPlayer and targetPlayer.Name
			or ("UserId:" .. tostring(entry.TargetUserId))
	end

	AppendToLog(entry)

	print(string.format(
		"[RaceAdmin] %s | %s → %s | Race: %s | Target: %s | Result: %s",
		entry.DateTime, entry.AdminName, command,
		entry.RaceId and tostring(entry.RaceId):sub(1, 16) or "—",
		entry.TargetName or "—",
		result or "OK"))
end

function RaceAdmin.GetRecentLog(count)
	count = count or 20
	local startIndex = math.max(1, #commandLog - count + 1)
	local recent = {}
	for i = startIndex, #commandLog do
		recent[#recent + 1] = commandLog[i]
	end
	return recent
end

function RaceAdmin.IsFullAdmin(player)
	return RaceUtil.GetPermissionLevel(player) >= RaceConfig.PERMISSIONS.ADMIN
end

local function IsRaceHost(player, race)
	if not race then return false end
	return race.HostPlayerId == player.UserId
end

function RaceAdmin.ValidateCommand(player, command, race)
	local def = RaceAdmin.COMMANDS[command]
	if not def then return false, "Unknown command: " .. tostring(command) end

	local perm = RaceUtil.GetPermissionLevel(player)

	if perm < def.MinPerm then
		return false, string.format(
			"Insufficient permissions (need level %d, have level %d)",
			def.MinPerm, perm)
	end

	if perm < RaceConfig.PERMISSIONS.ADMIN then
		if def.NeedRace and race and not IsRaceHost(player, race) then
			return false, "Hosts can only control races they created"
		end
	end

	if def.NeedRace and not race then
		return false, "No race selected or race was not found"
	end

	if def.ValidPhases and race then
		if not def.ValidPhases[race.Phase] then
			local valid = {}
			for phase in pairs(def.ValidPhases) do valid[#valid + 1] = phase end
			return false, string.format(
				"Command '%s' is not available in phase '%s' (valid: %s)",
				command, race.Phase, table.concat(valid, ", "))
		end
	end

	return true, "OK"
end

local function SendWebhookPayload(payload)
	if not RaceConfig.WEBHOOK.ENABLED then return end
	if not RaceConfig.WEBHOOK.URL or RaceConfig.WEBHOOK.URL == "" then return end

	task.spawn(function()
		local ok, err = pcall(function()
			HttpService:PostAsync(
				RaceConfig.WEBHOOK.URL,
				HttpService:JSONEncode(payload),
				Enum.HttpContentType.ApplicationJson)
		end)
		if not ok then
			warn("[RaceAdmin] Webhook POST failed: " .. tostring(err))
		end
	end)
end

function RaceAdmin.SendWebhookRaceFinished(race, results, fastestLap)
	if not RaceConfig.WEBHOOK.ENABLED then return end

	local lines = {}
	for _, r in ipairs(results) do
		if r.DNF then
			lines[#lines + 1] = string.format(
				"❌ DNF — %s (%s)",
				r.PlayerName, r.DNFReason or "unknown reason")
		else
			local penaltyNote = ""
			if r.PositionPenalty and r.PositionPenalty > 0 then
				penaltyNote = " (+" .. r.PositionPenalty .. " penalty)"
			end
			lines[#lines + 1] = string.format(
				"%s — %s | Time: %s | Best Lap: %s%s",
				RaceUtil.FormatPosition(r.FinalPosition),
				r.PlayerName,
				RaceUtil.FormatTime(r.TotalRaceTime or 0),
				(r.BestLapTime and r.BestLapTime < math.huge)
					and RaceUtil.FormatTime(r.BestLapTime) or "—",
				penaltyNote)
		end
	end

	local fastestLapNote = ""
	if fastestLap and fastestLap.UserId then
		local fl = Players:GetPlayerByUserId(fastestLap.UserId)
		fastestLapNote = string.format(
			"\n🏆 Fastest Lap: %s — %s (Lap %d)",
			fl and fl.Name or "Unknown",
			RaceUtil.FormatTime(fastestLap.Time),
			fastestLap.Lap)
	end

	SendWebhookPayload({
		embeds = {{
			title       = "🏁 Race Finished — " .. (race.TrackName or race.TrackId),
			description = table.concat(lines, "\n") .. fastestLapNote,
			color       = 3066993,
			footer      = { text = "Race ID: " .. race.RaceId .. " | " .. race.LapCount .. " laps" },
			timestamp   = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}},
	})
end

function RaceAdmin.SendWebhookRaceCreated(race)
	if not RaceConfig.WEBHOOK.ENABLED then return end

	local hostName = "SERVER"
	if race.HostPlayerId then
		local hp = Players:GetPlayerByUserId(race.HostPlayerId)
		hostName = hp and hp.Name or tostring(race.HostPlayerId)
	end

	SendWebhookPayload({
		embeds = {{
			title       = "🏍️ New Race Created",
			description = string.format(
				"**Track:** %s\n**Host:** %s (%s)\n**Laps:** %d\n**Max Racers:** %d\n**Password:** %s",
				race.TrackName or race.TrackId,
				hostName, race.HostType,
				race.LapCount, race.MaxRacers,
				race.Password and "Yes" or "No"),
			color     = 3447003,
			footer    = { text = "Race ID: " .. race.RaceId },
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}},
	})
end

function RaceAdmin.SendWebhookAntiCheat(playerName, cheatType, details)
	if not RaceConfig.WEBHOOK.ENABLED then return end

	SendWebhookPayload({
		embeds = {{
			title       = "⚠️ Anti-Cheat Alert",
			description = string.format(
				"**Player:** %s\n**Type:** %s\n**Details:** %s",
				playerName, cheatType, details),
			color     = 15158332,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}},
	})
end

do
	local count = 0
	for _ in pairs(RaceAdmin.COMMANDS) do count += 1 end

	print(string.format(
		"[RaceAdmin] v2.5 loaded | Commands: %d | Log capacity: %d | Webhook: %s",
		count, MAX_LOG_ENTRIES,
		RaceConfig.WEBHOOK.ENABLED and "ENABLED" or "disabled"))
end

return RaceAdmin