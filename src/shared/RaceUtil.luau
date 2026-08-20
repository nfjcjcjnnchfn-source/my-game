
local RaceUtil = {}

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local _raceConfig = nil
local function GetRaceConfig()
	if not _raceConfig then
		_raceConfig = require(ReplicatedStorage:WaitForChild("RaceConfig"))
	end
	return _raceConfig
end

function RaceUtil.FormatTime(seconds)
	if not seconds or seconds <= 0 then return "0:00.000" end
	if seconds == math.huge then return "—" end

	local minutes = math.floor(seconds / 60)
	local rem     = seconds - (minutes * 60)
	local sec     = math.floor(rem)
	local ms      = math.floor((rem % 1) * 1000)
	return string.format("%d:%02d.%03d", minutes, sec, ms)
end

function RaceUtil.FormatTimeShort(seconds)
	if not seconds or seconds <= 0 then return "0:00" end
	local minutes = math.floor(seconds / 60)
	local sec     = math.floor(seconds - (minutes * 60))
	return string.format("%d:%02d", minutes, sec)
end

function RaceUtil.FormatGap(gapSeconds)
	if not gapSeconds or gapSeconds <= 0 then return "—" end
	if gapSeconds < 60 then
		return string.format("+%.3f", gapSeconds)
	else
		return "+" .. RaceUtil.FormatTime(gapSeconds)
	end
end

function RaceUtil.FormatDelta(seconds)
	if not seconds or seconds < 0 then return "+0:00.000" end
	local minutes = math.floor(seconds / 60)
	local rem     = seconds - (minutes * 60)
	local sec     = math.floor(rem)
	local ms      = math.floor((rem - sec) * 1000)
	return string.format("+%d:%02d.%03d", minutes, sec, ms)
end

function RaceUtil.FormatGapShort(gapSeconds)
	if not gapSeconds or gapSeconds < 0 then return "—" end
	if gapSeconds < 0.001 then return "+0.000" end

	if gapSeconds < 60 then
		return string.format("+%.3f", gapSeconds)
	end
	local minutes = math.floor(gapSeconds / 60)
	local rem     = gapSeconds - (minutes * 60)
	local sec     = math.floor(rem)
	local ms      = math.floor((rem - sec) * 1000)
	return string.format("+%d:%02d.%03d", minutes, sec, ms)
end

function RaceUtil.ParseTimeStr(timeStr)
	if not timeStr or type(timeStr) ~= "string" then return nil end
	local m, s, ms = timeStr:match("(%d+):(%d+)%.(%d+)")
	if not m then return nil end
	return tonumber(m) * 60 + tonumber(s) + tonumber(ms) / 1000
end

function RaceUtil.FormatPosition(position)
	if not position or position <= 0 then return "—" end

	local lastTwo = position % 100
	local lastOne = position % 10
	local suffix

	if lastTwo >= 11 and lastTwo <= 13 then
		suffix = "th"
	elseif lastOne == 1 then
		suffix = "st"
	elseif lastOne == 2 then
		suffix = "nd"
	elseif lastOne == 3 then
		suffix = "rd"
	else
		suffix = "th"
	end

	return tostring(position) .. suffix
end

function RaceUtil.FormatPositionWithMedal(position)
	local base = RaceUtil.FormatPosition(position)
	local medals = { [1] = "🥇 ", [2] = "🥈 ", [3] = "🥉 " }
	return (medals[position] or "") .. base
end

local gamepassCache = {}

function RaceUtil.GetPermissionLevel(player)
	local config = GetRaceConfig()

	for _, adminId in ipairs(config.ADMIN_IDS) do
		if player.UserId == adminId then return config.PERMISSIONS.ADMIN end
	end

	if config.ADMIN_GROUP_ID > 0 then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(config.ADMIN_GROUP_ID)
		end)
		if ok and rank >= config.ADMIN_GROUP_MIN_RANK then
			return config.PERMISSIONS.ADMIN
		end
	end

	if config.HOST_GAMEPASS_ID == 0 then
		return config.PERMISSIONS.HOST
	end

	if config.HOST_GAMEPASS_ID > 0 then
		if gamepassCache[player.UserId] == nil then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(
					player.UserId, config.HOST_GAMEPASS_ID)
			end)
			gamepassCache[player.UserId] = ok and owns or false
		end
		if gamepassCache[player.UserId] then
			return config.PERMISSIONS.HOST
		end
	end

	return config.PERMISSIONS.PLAYER
end

function RaceUtil.UpdateGamepassCache(player, ownsGamepass)
	gamepassCache[player.UserId] = ownsGamepass
end

function RaceUtil.ClearGamepassCache(player)
	gamepassCache[player.UserId] = nil
end

function RaceUtil.IsAdmin(player)
	return RaceUtil.GetPermissionLevel(player) >= GetRaceConfig().PERMISSIONS.ADMIN
end

function RaceUtil.IsHost(player)
	return RaceUtil.GetPermissionLevel(player) >= GetRaceConfig().PERMISSIONS.HOST
end

function RaceUtil.ShallowCopy(original)
	local copy = {}
	for k, v in pairs(original) do copy[k] = v end
	return copy
end

function RaceUtil.DeepCopy(original)
	if type(original) ~= "table" then return original end
	local copy = {}
	for k, v in pairs(original) do
		copy[RaceUtil.DeepCopy(k)] = RaceUtil.DeepCopy(v)
	end
	return copy
end

function RaceUtil.DictCount(dictionary)
	local count = 0
	for _ in pairs(dictionary) do count += 1 end
	return count
end

function RaceUtil.DictKeys(dictionary)
	local keys = {}
	for k in pairs(dictionary) do keys[#keys + 1] = k end
	return keys
end

function RaceUtil.ArrayContains(array, value)
	for _, item in ipairs(array) do
		if item == value then return true end
	end
	return false
end

function RaceUtil.ArrayRemove(array, value)
	for i, item in ipairs(array) do
		if item == value then
			table.remove(array, i)
			return true
		end
	end
	return false
end

local raceIdCounter = 0

function RaceUtil.GenerateRaceId(hostType)
	raceIdCounter += 1
	local prefix    = (hostType == "server") and "SRV" or "PLR"
	local jobIdPart = tostring(game.JobId):sub(1, 8)
	return string.format("%s_%s_%d_%d", prefix, jobIdPart, raceIdCounter, os.time())
end

function RaceUtil.ValidateRaceCreation(data, player)
	local config      = GetRaceConfig()
	local TrackConfig = require(ReplicatedStorage:WaitForChild("TrackConfig"))

	if not data then return false, "No data provided" end

	if not data.TrackId or type(data.TrackId) ~= "string" then
		return false, "Invalid track selection"
	end

	local track = TrackConfig.GetTrack(data.TrackId)
	if not track then
		return false, "Track not found: " .. tostring(data.TrackId)
	end
	if track.Enabled == false then
		return false, "Track is currently disabled: " .. track.DisplayName
	end

	if not data.Laps or type(data.Laps) ~= "number" then
		return false, "Invalid lap count"
	end
	data.Laps = math.floor(data.Laps)

	local maxLaps = math.min(config.LIMITS.MAX_LAPS, track.MaxLaps)
	if data.Laps < config.LIMITS.MIN_LAPS then
		return false, "Minimum laps: " .. config.LIMITS.MIN_LAPS
	end
	if data.Laps > maxLaps then
		return false, "Maximum laps for this track: " .. maxLaps
	end

	if data.MaxRacers ~= nil then
		if type(data.MaxRacers) ~= "number" then
			return false, "Invalid racer limit"
		end
		data.MaxRacers = math.floor(data.MaxRacers)

		local maxRacers = math.min(config.LIMITS.MAX_RACERS, track.MaxRacers)
		if data.MaxRacers < config.LIMITS.MIN_RACERS then
			return false, "Minimum racers: " .. config.LIMITS.MIN_RACERS
		end
		if data.MaxRacers > maxRacers then
			return false, "Maximum racers for this track: " .. maxRacers
		end
	end

	if data.Password ~= nil then
		if type(data.Password) ~= "string" then
			return false, "Invalid password format"
		end
		if #data.Password > 20 then
			return false, "Password too long (maximum 20 characters)"
		end
	end

	return true, nil
end

function RaceUtil.IsRacerAhead(racerA, racerB)
	if racerA.Finished and not racerB.Finished then return true end
	if not racerA.Finished and racerB.Finished then return false end

	if racerA.Finished and racerB.Finished then
		return (racerA.FinishPosition or 999) < (racerB.FinishPosition or 999)
	end

	if not racerA.DNF and racerB.DNF then return true end
	if racerA.DNF and not racerB.DNF then return false end

	if racerA.CurrentLap ~= racerB.CurrentLap then
		return racerA.CurrentLap > racerB.CurrentLap
	end

	if racerA.CurrentCheckpoint ~= racerB.CurrentCheckpoint then
		return racerA.CurrentCheckpoint > racerB.CurrentCheckpoint
	end

	return false
end

function RaceUtil.ApplyPenalties(results)
	local config = GetRaceConfig()

	for _, r in ipairs(results) do
		if not r.DNF then
			local posPenalty = 0

			-- Penalise CUTS, not skipped panels. MissedCheckpoints counts every
			-- checkpoint jumped over, so a single cut past four panels cost four
			-- positions and demoted the on-track winner to 2nd (which then handed
			-- out the 2nd-place badge). One mistake is now one position.
			if r.CutCount and r.CutCount > 0 then
				posPenalty += r.CutCount * config.POSITION_PENALTY_PER_CUT
			end

			if r.FalseStart and config.FALSE_START_PENALTY_TYPE == "POSITION" then
				posPenalty += config.FALSE_START_POSITION_PENALTY
			end

			r.PositionPenalty  = posPenalty
			r.AdjustedPosition = (r.Position or 999) + posPenalty

			local timePenalty = 0
			if r.FalseStart and config.FALSE_START_PENALTY_TYPE == "TIME" then
				timePenalty = config.FALSE_START_TIME_PENALTY
			end
			r.AdjustedTotalTime = (r.TotalRaceTime or 0) + timePenalty
		end
	end

	local finishers, dnfs = {}, {}
	for _, r in ipairs(results) do
		if r.DNF then
			dnfs[#dnfs + 1] = r
		else
			finishers[#finishers + 1] = r
		end
	end

	table.sort(finishers, function(a, b)
		if a.AdjustedPosition ~= b.AdjustedPosition then
			return a.AdjustedPosition < b.AdjustedPosition
		end
		return (a.AdjustedTotalTime or 0) < (b.AdjustedTotalTime or 0)
	end)

	for pos, r in ipairs(finishers) do r.FinalPosition = pos end
	for i, r in ipairs(dnfs) do r.FinalPosition = #finishers + i end

	local sorted = {}
	for _, r in ipairs(finishers) do sorted[#sorted + 1] = r end
	for _, r in ipairs(dnfs)      do sorted[#sorted + 1] = r end
	return sorted
end

RaceUtil.VERSION = "2.5"

return RaceUtil