
local RaceDataStore = {}

local Players           = game:GetService("Players")
local DataStoreService  = game:GetService("DataStoreService")
local BadgeService      = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RaceConfig = require(ReplicatedStorage:WaitForChild("RaceConfig"))
local RaceUtil   = require(ReplicatedStorage:WaitForChild("RaceUtil"))

local PlayerDataStore = DataStoreService:GetDataStore(RaceConfig.DATASTORE_NAME)

local leaderboardStores = {}
local usernameCache = {}

local function GetLeaderboardStore(categoryKey)
	if not leaderboardStores[categoryKey] then
		leaderboardStores[categoryKey] = DataStoreService:GetOrderedDataStore(categoryKey)
	end
	return leaderboardStores[categoryKey]
end

local sessionCache = {}
-- Fastest-lap bike names shown on track records; refreshed on PB writes.
local bestLapBikeCache = {}
local dirtyFlags   = {}
local saveLocks    = {}

local MAX_RETRIES        = 3
local BASE_DELAY_SECONDS = 1

local function RetryDataStoreCall(operationName, func, ...)
	local args = { ... }

	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(function()
			return func(table.unpack(args))
		end)

		if ok then return true, result end

		warn(string.format("[RaceDataStore] %s attempt %d/%d failed: %s",
			operationName, attempt, MAX_RETRIES, tostring(result)))

		if attempt < MAX_RETRIES then
			task.wait(BASE_DELAY_SECONDS * (2 ^ (attempt - 1)))
		end
	end

	warn("[RaceDataStore] " .. operationName .. " FAILED after " .. MAX_RETRIES .. " attempts")
	return false, nil
end

local function ValidateAndMigrateData(rawData)
	local template = RaceConfig.NewPlayerStats()

	if type(rawData) ~= "table" then
		return RaceUtil.DeepCopy(template)
	end

	for fieldName, defaultValue in pairs(template) do
		if rawData[fieldName] == nil then
			rawData[fieldName] = RaceUtil.DeepCopy(defaultValue)
		end
	end

	local dictFields = {
		"BestLapTimes", "BestLapBikes", "AverageLapTimes", "TotalLapTimesSum", "TotalLapTimesCount",
	}
	for _, field in ipairs(dictFields) do
		if type(rawData[field]) ~= "table" then rawData[field] = {} end
	end

	local numFields = {
		"FirstPlaceFinishes", "SecondPlaceFinishes", "ThirdPlaceFinishes",
		"TotalRacesEntered", "TotalRacesFinished", "TotalDNFs",
		"TotalCuts", "TotalLapsCompleted",
	}
	for _, field in ipairs(numFields) do
		if type(rawData[field]) ~= "number" then rawData[field] = 0 end
	end

	return rawData
end

local function MergePlayerStats(old, new)
	if not old then return new end
	if not new then return old end

	local merged = {}

	local counterFields = {
		"FirstPlaceFinishes", "SecondPlaceFinishes", "ThirdPlaceFinishes",
		"TotalRacesEntered",  "TotalRacesFinished",  "TotalDNFs",
		"TotalCuts",          "TotalLapsCompleted",
	}
	for _, f in ipairs(counterFields) do
		merged[f] = math.max(tonumber(old[f]) or 0, tonumber(new[f]) or 0)
	end

	merged.BestLapTimes = {}
	merged.BestLapBikes = {}
	for trackId, t in pairs(old.BestLapTimes or {}) do
		merged.BestLapTimes[trackId] = t
		merged.BestLapBikes[trackId] = (old.BestLapBikes or {})[trackId]
	end
	for trackId, t in pairs(new.BestLapTimes or {}) do
		local cur = merged.BestLapTimes[trackId]
		if not cur or t < cur then
			merged.BestLapTimes[trackId] = t
			merged.BestLapBikes[trackId] = (new.BestLapBikes or {})[trackId]
		end
	end

	merged.TotalLapTimesSum   = {}
	merged.TotalLapTimesCount = {}
	local trackIds = {}
	for t in pairs(old.TotalLapTimesCount or {}) do trackIds[t] = true end
	for t in pairs(new.TotalLapTimesCount or {}) do trackIds[t] = true end
	for trackId in pairs(trackIds) do
		local oldC = (old.TotalLapTimesCount or {})[trackId] or 0
		local newC = (new.TotalLapTimesCount or {})[trackId] or 0
		if newC >= oldC then
			merged.TotalLapTimesCount[trackId] = newC
			merged.TotalLapTimesSum[trackId]   = (new.TotalLapTimesSum or {})[trackId] or 0
		else
			merged.TotalLapTimesCount[trackId] = oldC
			merged.TotalLapTimesSum[trackId]   = (old.TotalLapTimesSum or {})[trackId] or 0
		end
	end

	merged.AverageLapTimes = {}
	for trackId, sum in pairs(merged.TotalLapTimesSum) do
		local count = merged.TotalLapTimesCount[trackId] or 0
		if count > 0 then merged.AverageLapTimes[trackId] = sum / count end
	end

	return merged
end

function RaceDataStore.LoadPlayerData(player)
	local userId = player.UserId

	if sessionCache[userId] then return sessionCache[userId] end

	print("[RaceDataStore] Loading data for " .. player.Name .. " (UserId: " .. userId .. ")")

	local ok, rawData = RetryDataStoreCall(
		"Load:" .. player.Name,
		PlayerDataStore.GetAsync,
		PlayerDataStore,
		"player_" .. userId)

	local playerData = ValidateAndMigrateData(ok and rawData or nil)

	sessionCache[userId] = playerData
	dirtyFlags[userId]   = false

	if ok and rawData then
		print(string.format("[RaceDataStore] Loaded %s | Races: %d | 1st: %d | DNFs: %d",
			player.Name,
			playerData.TotalRacesEntered,
			playerData.FirstPlaceFinishes,
			playerData.TotalDNFs))
	else
		warn("[RaceDataStore] Could not load " .. player.Name .. " — using fresh template")
	end

	return playerData
end

function RaceDataStore.SavePlayerData(player, force)
	local userId = player.UserId

	if not force and not dirtyFlags[userId] then return true end

	if saveLocks[userId] then
		warn("[RaceDataStore] Save already in progress for " .. player.Name .. " — skipping")
		return false
	end

	local data = sessionCache[userId]
	if not data then
		warn("[RaceDataStore] No cached data for " .. player.Name .. " — cannot save")
		return false
	end

	saveLocks[userId] = true

	local ok = RetryDataStoreCall(
		"Save:" .. player.Name,
		PlayerDataStore.UpdateAsync,
		PlayerDataStore,
		"player_" .. userId,
		function(oldRaw)
			local oldValid = oldRaw and ValidateAndMigrateData(oldRaw) or nil
			return MergePlayerStats(oldValid, data)
		end)

	saveLocks[userId] = nil

	if ok then
		dirtyFlags[userId] = false
		print("[RaceDataStore] Saved " .. player.Name)
	else
		warn("[RaceDataStore] Failed to save " .. player.Name)
	end

	return ok
end

function RaceDataStore.GetPlayerStats(player)
	local data = sessionCache[player.UserId] or RaceDataStore.LoadPlayerData(player)
	return RaceUtil.DeepCopy(data)
end

function RaceDataStore.GetPlayerStatsByUserId(userId)
	if sessionCache[userId] then
		return RaceUtil.DeepCopy(sessionCache[userId])
	end

	local ok, rawData = RetryDataStoreCall(
		"GetById:" .. userId,
		PlayerDataStore.GetAsync,
		PlayerDataStore,
		"player_" .. userId)

	if ok and rawData then
		return ValidateAndMigrateData(rawData)
	end

	return nil
end

function RaceDataStore.UpdateAfterRace(player, raceResult)
	local userId = player.UserId
	local data   = sessionCache[userId] or RaceDataStore.LoadPlayerData(player)

	if not raceResult then
		warn("[RaceDataStore] No race result provided for " .. player.Name)
		return
	end

	local trackId  = raceResult.TrackId
	local finalPos = raceResult.FinalPosition
	local isDNF    = raceResult.DNF or false

	print(string.format("[RaceDataStore] Updating %s | Track: %s | Position: %s | Cuts: %d | Laps: %d",
		player.Name, tostring(trackId),
		isDNF and "DNF" or RaceUtil.FormatPosition(finalPos),
		raceResult.Cuts or 0,
		raceResult.LapsCompleted or 0))

	data.TotalRacesEntered = (data.TotalRacesEntered or 0) + 1

	if isDNF then
		data.TotalDNFs = (data.TotalDNFs or 0) + 1
	else
		data.TotalRacesFinished = (data.TotalRacesFinished or 0) + 1

		if finalPos == 1 and (raceResult.FieldSize or 1) >= 2 then
			data.FirstPlaceFinishes = (data.FirstPlaceFinishes or 0) + 1
		elseif finalPos == 2 then
			data.SecondPlaceFinishes = (data.SecondPlaceFinishes or 0) + 1
		elseif finalPos == 3 then
			data.ThirdPlaceFinishes = (data.ThirdPlaceFinishes or 0) + 1
		end
	end

	data.TotalCuts          = (data.TotalCuts or 0) + (raceResult.Cuts or 0)
	data.TotalLapsCompleted = (data.TotalLapsCompleted or 0) + (raceResult.LapsCompleted or 0)

	local newPersonalBest = false

	if trackId and raceResult.BestLap and raceResult.BestLap < math.huge then
		local currentBest = data.BestLapTimes[trackId]
		if not currentBest or raceResult.BestLap < currentBest then
			data.BestLapTimes[trackId] = raceResult.BestLap
			if raceResult.Bike then
				data.BestLapBikes = data.BestLapBikes or {}
				data.BestLapBikes[trackId] = raceResult.Bike
				bestLapBikeCache[trackId .. "_" .. userId] = raceResult.Bike
			end
			newPersonalBest = true
			print(string.format("[RaceDataStore] New personal best for %s on %s: %s",
				player.Name, trackId, RaceUtil.FormatTime(raceResult.BestLap)))
		end
	end

	if trackId and raceResult.LapTimes and #raceResult.LapTimes > 0 then
		local sum   = data.TotalLapTimesSum[trackId] or 0
		local count = data.TotalLapTimesCount[trackId] or 0

		for _, lapTime in ipairs(raceResult.LapTimes) do
			if lapTime and lapTime > 0 and lapTime < math.huge then
				sum   += lapTime
				count += 1
			end
		end

		data.TotalLapTimesSum[trackId]   = sum
		data.TotalLapTimesCount[trackId] = count

		if count > 0 then
			data.AverageLapTimes[trackId] = sum / count
		end
	end

	raceResult._newPersonalBest = newPersonalBest

	dirtyFlags[userId] = true

	task.spawn(RaceDataStore.SavePlayerData, player, true)
	task.spawn(RaceDataStore.UpdateGlobalLeaderboards, player, data, raceResult)
	task.spawn(RaceDataStore.CheckAndAwardBadges, player, data, raceResult)

	print("[RaceDataStore] Stats updated for " .. player.Name)
end

-- Persist a personal best THE MOMENT the lap is completed.
--
-- Best laps used to reach the global board only via UpdateAfterRace at EndRace,
-- so a record was lost whenever the race never reached results for that player:
-- they left, the race was cancelled, or the server shut down. That is the
-- "he set a world record but it never showed up" case. Writing here makes the
-- board write independent of how the race ends; the EndRace write still runs
-- and is idempotent (keep-min).
function RaceDataStore.RecordBestLap(player, trackId, lapTime, bike)
	if not trackId or trackId == "" then return false end
	if type(lapTime) ~= "number" or lapTime <= 0 or lapTime >= math.huge then return false end

	local userId = player.UserId
	local data   = sessionCache[userId] or RaceDataStore.LoadPlayerData(player)

	local current = data.BestLapTimes[trackId]
	if current and lapTime >= current then return false end

	data.BestLapTimes[trackId] = lapTime
	if bike then
		data.BestLapBikes = data.BestLapBikes or {}
		data.BestLapBikes[trackId] = bike
		bestLapBikeCache[trackId .. "_" .. userId] = bike
	end
	dirtyFlags[userId] = true

	if game.PrivateServerId ~= "" then
		warn(string.format("[RaceDataStore] %s set %s on %s — PRIVATE server, track record NOT written to the global board",
			player.Name, RaceUtil.FormatTime(lapTime), tostring(trackId)))
		return false
	end

	local key   = RaceConfig.GetBestLapLeaderboardKey(trackId)
	local lapMs = math.floor(lapTime * 1000)
	local store = GetLeaderboardStore(key)

	local ok = RetryDataStoreCall("BestLap:" .. tostring(trackId), store.UpdateAsync, store,
		tostring(userId), function(old)
			if old and old > 0 and old <= lapMs then return nil end
			return lapMs
		end)

	if ok then
		print(string.format("[RaceDataStore] Track record WRITTEN | %s | %s | %s (%d ms) | key=%s",
			player.Name, tostring(trackId), RaceUtil.FormatTime(lapTime), lapMs, key))
	else
		warn(string.format("[RaceDataStore] Track record WRITE FAILED | %s | %s | %s — it will not appear on the records board",
			player.Name, tostring(trackId), RaceUtil.FormatTime(lapTime)))
	end

	return ok
end

function RaceDataStore.UpdateGlobalLeaderboards(player, playerData, raceResult)
	-- Private/reserved servers can't set global records: exploit lobbies
	-- (admin fly etc.) were producing unbeatable times. Personal stats still
	-- save everywhere — only the shared boards are gated.
	if game.PrivateServerId ~= "" then
		print("[RaceDataStore] Private server — skipping global leaderboard writes for " .. player.Name)
		return
	end
	local playerKey = tostring(player.UserId)

	local updates = {
		{ RaceConfig.LEADERBOARD_KEYS.MOST_FIRST_PLACE,     playerData.FirstPlaceFinishes  or 0 },
		{ RaceConfig.LEADERBOARD_KEYS.MOST_SECOND_PLACE,    playerData.SecondPlaceFinishes or 0 },
		{ RaceConfig.LEADERBOARD_KEYS.MOST_THIRD_PLACE,     playerData.ThirdPlaceFinishes  or 0 },
		{ RaceConfig.LEADERBOARD_KEYS.MOST_RACES_COMPLETED, playerData.TotalRacesFinished  or 0 },
	}

	if raceResult.TrackId then
		-- Write the ALL-TIME personal best, never the per-race best: SetAsync
		-- with the race value let a slower later race overwrite a faster record
		-- (RasorSharp0 0:40.432 got replaced by 0:40.911).
		local allTimeBest = playerData.BestLapTimes and playerData.BestLapTimes[raceResult.TrackId]
		local bestLap = allTimeBest or raceResult.BestLap
		if bestLap and bestLap < math.huge then
			local lapKey = RaceConfig.GetBestLapLeaderboardKey(raceResult.TrackId)
			local lapMs  = math.floor(bestLap * 1000)
			updates[#updates + 1] = { lapKey, lapMs, isLap = true }
		end
	end

	local successCount, failCount = 0, 0

	for _, update in ipairs(updates) do
		local key, value = update[1], update[2]
		if value > 0 then
			local store = GetLeaderboardStore(key)
			local ok
			if update.isLap then
				-- Lap boards keep the smallest (fastest) value ever written,
				-- even against concurrent writes from other servers.
				ok = RetryDataStoreCall("LB:" .. key, store.UpdateAsync, store, playerKey, function(old)
					if old and old > 0 and old <= value then return nil end
					return value
				end)
			else
				-- Counts only grow: keep-max guards against a server holding a
				-- stale session clobbering a higher total.
				ok = RetryDataStoreCall("LB:" .. key, store.UpdateAsync, store, playerKey, function(old)
					if old and old >= value then return nil end
					return value
				end)
			end
			if ok then successCount += 1 else failCount += 1 end
		end
	end

	if failCount > 0 then
		warn(string.format("[RaceDataStore] Leaderboard update for %s: %d succeeded, %d failed",
			player.Name, successCount, failCount))
	end
end

function RaceDataStore.GetGlobalLeaderboard(category, maxEntries)
	-- Clamp: client-supplied sizes over 100 make GetSortedAsync throw.
	maxEntries = math.clamp(tonumber(maxEntries) or RaceConfig.UI.GLOBAL_LB_MAX_ENTRIES, 1, 100)

	if not category or category == "" then
		category = RaceConfig.LEADERBOARD_KEYS.MOST_FIRST_PLACE
	end

	local isLapTime = category:find("BestLap") ~= nil
	local store     = GetLeaderboardStore(category)

	local ok, pages = RetryDataStoreCall(
		"GetLB:" .. category,
		store.GetSortedAsync,
		store,
		isLapTime,
		maxEntries)

	if not ok or not pages then return {} end

	local results = {}
	for rank, entry in ipairs(pages:GetCurrentPage()) do
		local userId = tonumber(entry.key)
		local value  = isLapTime and (entry.value / 1000) or entry.value

		-- GetNameFromUserIdAsync is throttled; cache per server lifetime.
		local name = usernameCache[userId]
		if not name then
			local nameOk, fetched = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			if nameOk and fetched then
				name = fetched
				usernameCache[userId] = fetched
			end
		end

		results[#results + 1] = {
			UserId = userId,
			Name   = name or ("Player " .. tostring(userId)),
			Value  = value,
			Rank   = rank,
		}
	end

	return results
end

function RaceDataStore.GetTrackRecords(trackId, maxEntries)
	if not trackId or trackId == "" then return {} end
	maxEntries = maxEntries or 10

	local key = RaceConfig.GetBestLapLeaderboardKey(trackId)
	local entries = RaceDataStore.GetGlobalLeaderboard(key, maxEntries)

	-- Attach the bike each record was set on (cached per server lifetime;
	-- PB writes refresh the cache directly).
	for _, entry in ipairs(entries) do
		local cacheKey = trackId .. "_" .. entry.UserId
		local bike = bestLapBikeCache[cacheKey]
		if bike == nil then
			local stats = RaceDataStore.GetPlayerStatsByUserId(entry.UserId)
			if stats then
				bike = stats.BestLapBikes and stats.BestLapBikes[trackId] or false
				bestLapBikeCache[cacheKey] = bike
			else
				-- Transient fetch failure: don't negative-cache "no bike" forever.
				bike = false
			end
		end
		if bike then entry.Bike = bike end
	end

	return entries
end

RaceDataStore.BADGE_IDS = {
	FIRST_RACE    = 2032733243347709,
	FIRST_WIN     = 683611843031232,
	SECOND_PLACE  = 113336458570145,
	THIRD_PLACE   = 412742364095569,
	WINS_10       = 2344836107610886,
	WINS_30       = 2959854306277554,
	PODIUM_10     = 0,
	RACE_HOST     = 0,
	SPEED_DEMON   = 0,
	IRON_WILL_50  = 0,
	CLEAN_RACER   = 0,
	RACES_100     = 0,
}
local function AwardBadgeSafely(player, badgeId, badgeName)
	if badgeId == 0 then return end

	local checkOk, alreadyHas = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if checkOk and alreadyHas then return end

	local awardOk = pcall(function()
		BadgeService:AwardBadge(player.UserId, badgeId)
	end)

	if awardOk then
		print(string.format("[RaceDataStore] 🏅 Badge awarded to %s: %s (ID: %d)",
			player.Name, badgeName, badgeId))
	end
end

function RaceDataStore.CheckAndAwardBadges(player, playerData, raceResult)
	local badges = RaceDataStore.BADGE_IDS

	if playerData.TotalRacesEntered >= 1 then
		AwardBadgeSafely(player, badges.FIRST_RACE, "First Race")
	end

	local wins = playerData.FirstPlaceFinishes or 0
	local seconds = playerData.SecondPlaceFinishes or 0
	local thirds = playerData.ThirdPlaceFinishes or 0

	if wins >= 1 then
		AwardBadgeSafely(player, badges.FIRST_WIN, "First Win")
	end
	if seconds >= 1 then
		AwardBadgeSafely(player, badges.SECOND_PLACE, "First 2nd Place")
	end
	if thirds >= 1 then
		AwardBadgeSafely(player, badges.THIRD_PLACE, "First 3rd Place")
	end

	if wins >= 10 then
		AwardBadgeSafely(player, badges.WINS_10, "10 Wins")
	end
	if wins >= 30 then
		AwardBadgeSafely(player, badges.WINS_30, "30 Wins")
	end

	local totalPodiums = wins + seconds + thirds
	if totalPodiums >= 10 then
		AwardBadgeSafely(player, badges.PODIUM_10, "Podium Regular")
	end

	if playerData.TotalRacesFinished >= 50 then
		AwardBadgeSafely(player, badges.IRON_WILL_50, "Iron Will")
	end
	if playerData.TotalRacesEntered >= 100 then
		AwardBadgeSafely(player, badges.RACES_100, "Century Racer")
	end

	if raceResult and not raceResult.DNF and (raceResult.Cuts or 0) == 0 then
		AwardBadgeSafely(player, badges.CLEAN_RACER, "Clean Racer")
	end
	if raceResult and raceResult._newPersonalBest then
		AwardBadgeSafely(player, badges.SPEED_DEMON, "Speed Demon")
	end
end

function RaceDataStore.AwardHostBadge(player)
	AwardBadgeSafely(player, RaceDataStore.BADGE_IDS.RACE_HOST, "Race Host")
end

function RaceDataStore.SaveAllPlayers()
	local count = 0
	for userId in pairs(sessionCache) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			task.spawn(RaceDataStore.SavePlayerData, player, true)
			count += 1
		end
	end
	print("[RaceDataStore] Force-save triggered for " .. count .. " player(s)")
	return count
end

function RaceDataStore.ResetPlayerStats(player)
	sessionCache[player.UserId] = ValidateAndMigrateData(nil)
	dirtyFlags[player.UserId]   = true
	task.spawn(RaceDataStore.SavePlayerData, player, true)
	warn("[RaceDataStore] ⚠️ Stats RESET for " .. player.Name)
	return true
end

function RaceDataStore.GetCacheDebugInfo()
	local info = {}
	for userId, data in pairs(sessionCache) do
		local player = Players:GetPlayerByUserId(userId)
		info[userId] = {
			Name         = player and player.Name or "unknown",
			IsDirty      = dirtyFlags[userId] or false,
			IsLocked     = saveLocks[userId] or false,
			RacesEntered = data.TotalRacesEntered or 0,
			FirstPlace   = data.FirstPlaceFinishes or 0,
		}
	end
	return info
end

function RaceDataStore.IsDataLoaded(player)
	return sessionCache[player.UserId] ~= nil
end

function RaceDataStore.GetCachedData(player)
	return sessionCache[player.UserId]
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(RaceDataStore.LoadPlayerData, player)
end)

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	if not sessionCache[userId] then return end

	print("[RaceDataStore] Player leaving: " .. player.Name .. " — saving data")

	if not RaceDataStore.SavePlayerData(player, true) then
		-- Usual cause: the post-race save is still in flight and holds the
		-- lock. Wait it out and retry the MERGING save; a raw overwrite is
		-- the very last resort (it bypasses merge and can clobber data).
		local deadline = os.clock() + 5
		local saved = false
		while os.clock() < deadline do
			task.wait(0.25)
			if not saveLocks[userId] then
				saved = RaceDataStore.SavePlayerData(player, true)
				break
			end
		end
		if not saved and not saveLocks[userId] then
			warn("[RaceDataStore] Merge save failed for " .. player.Name .. " — raw emergency save")
			pcall(function()
				PlayerDataStore:SetAsync("player_" .. userId, sessionCache[userId])
			end)
		end
	end

	sessionCache[userId] = nil
	dirtyFlags[userId]   = nil
	saveLocks[userId]    = nil
end)

task.spawn(function()
	local AUTO_SAVE_INTERVAL = 300

	while true do
		task.wait(AUTO_SAVE_INTERVAL)

		local saved = 0
		for userId, isDirty in pairs(dirtyFlags) do
			if isDirty then
				local player = Players:GetPlayerByUserId(userId)
				if player then
					task.spawn(RaceDataStore.SavePlayerData, player, false)
					saved += 1
				end
			end
		end

		if saved > 0 then
			print("[RaceDataStore] Auto-save: " .. saved .. " player(s) saved")
		end
	end
end)

game:BindToClose(function()
	print("[RaceDataStore] Server shutting down — emergency save for all players...")

	local remaining = 0
	local spawned   = 0
	for userId, data in pairs(sessionCache) do
		if dirtyFlags[userId] then
			remaining += 1
			spawned   += 1
			task.spawn(function()
				pcall(function()
					PlayerDataStore:UpdateAsync("player_" .. userId, function(oldRaw)
						local oldValid = oldRaw and ValidateAndMigrateData(oldRaw) or nil
						return MergePlayerStats(oldValid, data)
					end)
				end)
				remaining -= 1
			end)
		end
	end

	local deadline = tick() + 25
	while remaining > 0 and tick() < deadline do task.wait(0.1) end

	print(string.format(
		"[RaceDataStore] Emergency shutdown save complete (spawned: %d, still pending: %d)",
		spawned, remaining))
end)

for _, player in ipairs(Players:GetPlayers()) do
	if not sessionCache[player.UserId] then
		task.spawn(RaceDataStore.LoadPlayerData, player)
	end
end

do
	local configured, total = 0, 0
	local seen = {}
	local duplicates = {}
	for name, badgeId in pairs(RaceDataStore.BADGE_IDS) do
		total += 1
		if badgeId > 0 then
			configured += 1
			if seen[badgeId] then
				duplicates[#duplicates + 1] = string.format(
					"%s + %s → %d", seen[badgeId], name, badgeId)
			else
				seen[badgeId] = name
			end
		end
	end

	print(string.format(
		"\n💾 RaceDataStore v2.5 loaded\n   DataStore: %s\n   Retries: %d | Auto-save: every %ds\n   Badges configured: %d/%d\n",
		RaceConfig.DATASTORE_NAME, MAX_RETRIES, 300, configured, total))

	if #duplicates > 0 then
		warn("[RaceDataStore] ⚠️ Duplicate badge IDs detected (one badge, multiple slots):")
		for _, line in ipairs(duplicates) do warn("   • " .. line) end
	end
end

return RaceDataStore