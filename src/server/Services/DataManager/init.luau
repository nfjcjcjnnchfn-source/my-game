local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataManager = {};

local ServerConfig = require(ServerScriptService:WaitForChild("ServerConfiguration"))
local ProfileService = require(game:GetService("ServerStorage"):WaitForChild("ProfileService"));

local DEBUG = false;
local SAVE_IN_STUDIO = false;

local DATA_STORE_NAME = ServerConfig.DataStoreKey;
local PROFILE_TEMPLATE = require(script:WaitForChild("Template"));

local LOAD_TIMEOUT = 30
local LOAD_MAX_RETRIES = 5
local LOAD_RETRY_DELAY = 2
local SAVE_MAX_RETRIES = 4
local SAVE_RETRY_DELAY = 2
local AUTOSAVE_INTERVAL = 45
local SHUTDOWN_TIMEOUT = 30
local LOCK_TIMEOUT = 15
local RELEASE_MEMORY_TIME = 60

local MONOTONIC_STATS = { "Reborns", "SuperRebirths", "TotalKills", "TotalMuscle", "BestRank" }
local MONOTONIC_EQUIPMENTS = { "BestItem", "BestStage", "BestDna" }

local ProfileStore = ProfileService.GetProfileStore(DATA_STORE_NAME, PROFILE_TEMPLATE)

local Profiles = {};
local ProfileKeys = {};
local ProfileReleaseCallbacks = {};
local PlayerConnections = {};
local Locks = {};
local Released = {};
local Dirty = {};
local DataCache = {};
local LoadingPlayers = {};
local AutoSaveStarted = false

local isStudio = RunService:IsStudio()

local function Log(message)
	if DEBUG then
		print("[DataManager] " .. message)
	end
end

local function deepCopy(data)
	if type(data) ~= "table" then
		return data
	end

	local copy = {}
	for key, value in pairs(data) do
		if type(value) == "table" then
			copy[key] = deepCopy(value)
		else
			copy[key] = value
		end
	end
	return copy
end

local function copyTemplate()
	return deepCopy(PROFILE_TEMPLATE)
end

local function stripProfile(profileData)
	return profileData
end

local function restoreInto(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then
		return
	end

	for key in pairs(target) do
		if source[key] == nil then
			target[key] = nil
		end
	end

	for key, value in pairs(source) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			restoreInto(target[key], value)
		else
			target[key] = value
		end
	end
end

local function ensureTable(container, key)
	if type(container[key]) ~= "table" then
		local fallback = PROFILE_TEMPLATE[key]
		container[key] = type(fallback) == "table" and deepCopy(fallback) or {}
	end
end

local function sanitize(data)
	if type(data) ~= "table" then
		return
	end

	ensureTable(data, "leaderstats")
	ensureTable(data, "Equipments")
	ensureTable(data, "Stats")
	ensureTable(data, "Settings")
	ensureTable(data, "Gamepasses")
	ensureTable(data, "BanData")
	ensureTable(data, "Boosts")
	ensureTable(data, "UsedCodes")

	local eq = data.Equipments

	if type(eq.ItemsOwned) ~= "table" then eq.ItemsOwned = { 1 } end
	if type(eq.OwnedDnas) ~= "table" then eq.OwnedDnas = { 1 } end
	if type(eq.OwnedTransformations) ~= "table" then eq.OwnedTransformations = { "Bloodline" } end
	if type(eq.RebornShopData) ~= "table" then eq.RebornShopData = {} end
	if not table.find(eq.ItemsOwned, 1) then table.insert(eq.ItemsOwned, 1) end
	if not table.find(eq.OwnedDnas, 1) then table.insert(eq.OwnedDnas, 1) end

	if type(eq.CurrentItem) ~= "number" then eq.CurrentItem = 1 end
	if type(eq.BestItem) ~= "number" then eq.BestItem = 1 end
	if type(eq.CurrentStage) ~= "number" then eq.CurrentStage = 0 end
	if type(eq.BestStage) ~= "number" then eq.BestStage = 0 end
	if eq.CurrentDna == nil then eq.CurrentDna = 1 end
	if eq.BestDna == nil then eq.BestDna = 1 end
	if eq.EquippedTransformation == nil then eq.EquippedTransformation = "Bloodline" end

	if eq.BestItem < eq.CurrentItem then eq.BestItem = eq.CurrentItem end
	if eq.BestStage < eq.CurrentStage then eq.BestStage = eq.CurrentStage end
	if type(eq.BestDna) == "number" and type(eq.CurrentDna) == "number" and eq.BestDna < eq.CurrentDna then
		eq.BestDna = eq.CurrentDna
	end

	local stats = data.Stats
	for _, key in MONOTONIC_STATS do
		if type(stats[key]) ~= "number" then stats[key] = 0 end
	end
	if type(stats.Coins) ~= "number" then stats.Coins = 0 end
	if type(stats.Gold) ~= "number" then stats.Gold = 0 end
	if type(stats.CurrentMuscle) ~= "number" then stats.CurrentMuscle = 0 end
	if type(stats.CurrentFame) ~= "number" then stats.CurrentFame = 0 end
	if type(stats.RebornPoints) ~= "number" then stats.RebornPoints = 0 end

	if type(data.Warns) ~= "number" then data.Warns = 0 end
	if type(data.BanData.BanTime) ~= "number" then data.BanData.BanTime = 0 end
	if type(data.BanData.BanReason) ~= "string" then data.BanData.BanReason = "" end
end

local function enforceMonotonic(oldData, newData)
	if type(oldData) ~= "table" or type(newData) ~= "table" then
		return
	end

	if type(oldData.Stats) == "table" and type(newData.Stats) == "table" then
		for _, key in MONOTONIC_STATS do
			local previous = oldData.Stats[key]
			local current = newData.Stats[key]
			if type(previous) == "number" and type(current) == "number" and current < previous then
				newData.Stats[key] = previous
			end
		end
	end

	if type(oldData.Equipments) == "table" and type(newData.Equipments) == "table" then
		for _, key in MONOTONIC_EQUIPMENTS do
			local previous = oldData.Equipments[key]
			local current = newData.Equipments[key]
			if type(previous) == "number" and type(current) == "number" and current < previous then
				newData.Equipments[key] = previous
			end
		end
	end
end

local function waitForLock(player)
	local start = os.clock()
	while Locks[player] do
		if os.clock() - start > LOCK_TIMEOUT then
			Locks[player] = nil
			break
		end
		task.wait(0.05)
	end
end

local function markDirty(player)
	if player then
		Dirty[player] = true
	end
end

local function commitCache(player, profile)
	if not profile or type(profile.Data) ~= "table" then
		return
	end
	DataCache[player.UserId] = deepCopy(profile.Data)
end

local function applyMuscleStat(data)
	if type(data) ~= "table" then
		return
	end
	if type(data.leaderstats) ~= "table" or type(data.Stats) ~= "table" then
		return
	end

	local muscle = tonumber(data.Stats.CurrentMuscle) or 0
	if muscle ~= muscle or muscle == math.huge or muscle < 0 then
		muscle = 0
	end

	local settings = data.Settings
	if type(settings) == "table" and settings.Conceal == true then
		local hidden = tonumber(settings.ConcealPower) or 0
		if hidden ~= hidden or hidden == math.huge or hidden < 0 then
			hidden = 0
		end
		if hidden < muscle then
			muscle = hidden
		end
	end

	data.leaderstats.Muscle = muscle
end

local function syncLeaderstats(player, data)
	applyMuscleStat(data)

	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats or type(data.leaderstats) ~= "table" then
		return
	end

	for _, stat in leaderstats:GetChildren() do
		local newValue = data.leaderstats[stat.Name]
		if newValue ~= nil then
			pcall(function()
				if stat:IsA("StringValue") then
					stat.Value = tostring(newValue)
				elseif stat:IsA("NumberValue") or stat:IsA("IntValue") then
					stat.Value = tonumber(newValue) or 0
				else
					stat.Value = newValue
				end
			end)
		end
	end
end

local function replicate(player, data)
	if not player:IsDescendantOf(Players) then
		return
	end

	local remoteEvent = ReplicatedStorage:FindFirstChild("RemoteEvent")
	if not remoteEvent then
		return
	end

	pcall(function()
		remoteEvent:FireClient(player, "UpdateLocalData", data)
	end)
end

local function cleanupPlayer(player)
	Locks[player] = nil

	if ProfileReleaseCallbacks[player] then
		ProfileReleaseCallbacks[player] = nil
	end

	if LoadingPlayers[player.UserId] then
		LoadingPlayers[player.UserId] = nil
	end

	if PlayerConnections[player] then
		PlayerConnections[player]:Disconnect()
		PlayerConnections[player] = nil
	end
end

local function trySave(profile)
	if not profile then
		return true
	end

	if profile.IsFake then
		pcall(function()
			profile:Save()
		end)
		return true
	end

	if type(profile.IsActive) ~= "function" then
		return false
	end

	for attempt = 1, SAVE_MAX_RETRIES do
		if not profile:IsActive() then
			return false
		end

		local ok = pcall(function()
			profile:Save()
		end)

		if ok then
			return true
		end

		Log(("Save attempt %d failed"):format(attempt))
		task.wait(SAVE_RETRY_DELAY)
	end

	return false
end

local function saveProfile(player, forceDataStore)
	local profile = Profiles[player]
	if not profile then
		return false
	end

	waitForLock(player)

	local saveSuccess = true
	if forceDataStore then
		saveSuccess = trySave(profile)
	end

	commitCache(player, profile)

	if saveSuccess then
		Dirty[player] = nil
	end

	return saveSuccess
end

local function releaseProfile(player)
	waitForLock(player)
	Released[player] = true

	local profile = Profiles[player]
	if profile then
		commitCache(player, profile)

		if profile.IsFake then
			pcall(function()
				profile:Save()
			end)
		else
			if type(profile.IsActive) == "function" and profile:IsActive() then
				pcall(function()
					profile:Save()
				end)
			end
			for _ = 1, SAVE_MAX_RETRIES do
				local ok = pcall(function()
					profile:Release()
				end)
				if ok then
					break
				end
				task.wait(SAVE_RETRY_DELAY)
			end
		end

		Profiles[player] = nil
		ProfileKeys[player] = nil
	end

	Dirty[player] = nil
	cleanupPlayer(player)

	task.delay(RELEASE_MEMORY_TIME, function()
		Released[player] = nil
	end)
end

local function startAutoSave()
	if AutoSaveStarted then
		return
	end
	AutoSaveStarted = true

	task.spawn(function()
		while task.wait(AUTOSAVE_INTERVAL) do
			for player, profile in pairs(Profiles) do
				if not profile then
					Dirty[player] = nil
					continue
				end
				if not Dirty[player] then
					continue
				end
				if Locks[player] then
					continue
				end

				if profile.IsFake then
					commitCache(player, profile)
					Dirty[player] = nil
				elseif type(profile.IsActive) == "function" and profile:IsActive() then
					commitCache(player, profile)
					local ok = pcall(function()
						profile:Save()
					end)
					if ok then
						Dirty[player] = nil
					end
				end
			end
		end
	end)
end

local function makeFakeProfile(player, data)
	return {
		Data = data,
		IsActive = true,
		AddUserId = function() end,
		Reconcile = function() end,
		ListenToRelease = function() end,
		Release = function(self)
			DataCache[player.UserId] = deepCopy(self.Data)
		end,
		Save = function(self)
			DataCache[player.UserId] = deepCopy(self.Data)
		end,
		IsFake = true,
		Player = player,
	}
end

function DataManager:LoadPlayer(player: Player)
	if not player or not player.IsA then
		return nil
	end

	if Profiles[player] then
		return Profiles[player].Data
	end

	Released[player] = nil

	if isStudio and not SAVE_IN_STUDIO then
		local data = DataCache[player.UserId] and deepCopy(DataCache[player.UserId]) or copyTemplate()
		sanitize(data)
		applyMuscleStat(data)

		local fakeProfile = makeFakeProfile(player, data)
		Profiles[player] = fakeProfile

		if not PlayerConnections[player] then
			PlayerConnections[player] = player:GetPropertyChangedSignal("Parent"):Connect(function()
				if not player.Parent then
					DataManager:UnloadPlayer(player)
				end
			end)
		end

		return fakeProfile.Data
	end

	if LoadingPlayers[player.UserId] then
		local start = tick()
		while LoadingPlayers[player.UserId] and (tick() - start) < LOAD_TIMEOUT do
			task.wait(0.1)
		end
		if Profiles[player] then
			return Profiles[player].Data
		end
	end

	LoadingPlayers[player.UserId] = true

	local profileKey = string.format("%s_%s", DATA_STORE_NAME, player.UserId)

	local profile = nil
	local retries = 0

	while not profile and retries < LOAD_MAX_RETRIES do
		local success, result = pcall(function()
			return ProfileStore:LoadProfileAsync(profileKey, "ForceLoad")
		end)

		if success and result then
			profile = result
		else
			retries += 1
			Log(("Load attempt %d failed for %s"):format(retries, player.Name))
			task.wait(LOAD_RETRY_DELAY)
		end

		if not player:IsDescendantOf(Players) then
			LoadingPlayers[player.UserId] = nil
			if profile then
				pcall(function()
					profile:Release()
				end)
			end
			return nil
		end
	end

	if profile == nil then
		LoadingPlayers[player.UserId] = nil
		cleanupPlayer(player)
		player:Kick("Failed to load your data. Please rejoin in a minute.")
		return nil
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	if not profile:IsActive() then
		LoadingPlayers[player.UserId] = nil
		pcall(function()
			profile:Release()
		end)
		cleanupPlayer(player)
		player:Kick("Your data is currently in use on another server. Please rejoin.")
		return nil
	end

	sanitize(profile.Data)
	applyMuscleStat(profile.Data)

	Profiles[player] = profile
	ProfileKeys[player] = profileKey
	DataCache[player.UserId] = deepCopy(profile.Data)
	LoadingPlayers[player.UserId] = nil

	local function onRelease()
		Log(("Profile %s released"):format(player.Name))
		Released[player] = true
		if Profiles[player] then
			Profiles[player] = nil
			ProfileKeys[player] = nil
		end
		cleanupPlayer(player)
	end

	ProfileReleaseCallbacks[player] = onRelease
	profile:ListenToRelease(onRelease)

	if not PlayerConnections[player] then
		PlayerConnections[player] = player:GetPropertyChangedSignal("Parent"):Connect(function()
			if not player.Parent then
				DataManager:UnloadPlayer(player)
			end
		end)
	end

	if not player:IsDescendantOf(Players) then
		DataManager:UnloadPlayer(player)
		return nil
	end

	return profile.Data
end

function DataManager:UnloadPlayer(player)
	if not player then
		return
	end

	if not Profiles[player] then
		cleanupPlayer(player)
		return
	end

	releaseProfile(player)
end

function DataManager:GetPlayerData(player)
	if not player then
		return nil
	end

	local profile = Profiles[player]
	if profile and type(profile.Data) == "table" then
		return profile.Data
	end

	return nil
end

function DataManager:UpdatePlayerData(player, callback, options)
	if not player or not callback then
		return false
	end

	waitForLock(player)

	if Released[player] then
		return false
	end

	local profile = Profiles[player]
	if not profile or type(profile.Data) ~= "table" then
		return false
	end

	Locks[player] = true

	local data = profile.Data
	local snapshot = deepCopy(data)
	local ok = pcall(callback, data)

	if not ok then
		restoreInto(data, snapshot)
	elseif not (options and options.allowDecrease) then
		enforceMonotonic(snapshot, data)
	end

	sanitize(data)
	applyMuscleStat(data)

	DataCache[player.UserId] = deepCopy(data)
	Locks[player] = nil

	markDirty(player)
	syncLeaderstats(player, data)

	if not (options and options.skipReplicate) then
		replicate(player, data)
	end

	return ok
end

function DataManager:ForceSave(player)
	if not player then
		return false
	end
	return saveProfile(player, true)
end

function DataManager:ForceSaveAll()
	local successCount = 0
	for player in pairs(Profiles) do
		if saveProfile(player, true) then
			successCount += 1
		end
	end
	return successCount
end

function DataManager:Shutdown()
	Log("Shutting down")

	local state = { pending = 0 }

	for player, profile in pairs(Profiles) do
		if profile then
			state.pending += 1
			task.spawn(function()
				releaseProfile(player)
				state.pending -= 1
			end)
		end
	end

	local deadline = os.clock() + SHUTDOWN_TIMEOUT
	while state.pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end

	for _, connection in pairs(PlayerConnections) do
		connection:Disconnect()
	end

	Profiles = {}
	ProfileKeys = {}
	LoadingPlayers = {}
	Dirty = {}
	Locks = {}
	ProfileReleaseCallbacks = {}
	PlayerConnections = {}
end

function DataManager:GetCacheSize()
	local size = 0
	for _ in pairs(DataCache) do
		size += 1
	end
	return size
end

function DataManager:ClearCache()
	DataCache = {}
end

function DataManager:GetPlayerCount()
	local count = 0
	for _ in pairs(Profiles) do
		count += 1
	end
	return count
end

function DataManager:GetProfileStore()
	return ProfileStore
end

function DataManager:GetDataStoreName()
	return DATA_STORE_NAME
end

function DataManager:GetOfflineProfile(userId)
	if not userId then
		return nil, "Invalid userId"
	end

	for player, profile in pairs(Profiles) do
		if player.UserId == userId then
			return deepCopy(profile.Data), "online"
		end
	end

	if DataCache[userId] then
		return deepCopy(DataCache[userId]), "cache"
	end

	local profileKey = string.format("%s_%s", DATA_STORE_NAME, userId)
	local profile = nil
	local retries = 0

	while not profile and retries < 3 do
		local success, result = pcall(function()
			return ProfileStore:LoadProfileAsync(profileKey)
		end)
		if success then
			profile = result
		else
			retries += 1
			task.wait(1)
		end
	end

	if not profile then
		return nil, "Failed to load profile"
	end

	if not profile:IsActive() then
		return nil, "Profile not active (player may be online in another server)"
	end

	profile:Reconcile()
	sanitize(profile.Data)
	applyMuscleStat(profile.Data)
	local data = deepCopy(stripProfile(profile.Data))
	pcall(function()
		profile:Release()
	end)
	return data, "loaded"
end

function DataManager:UpdateOfflineProfile(userId, callback)
	if not userId or not callback then
		return false, "Invalid arguments"
	end

	for player in pairs(Profiles) do
		if player.UserId == userId then
			return DataManager:UpdatePlayerData(player, callback), "online"
		end
	end

	local profileKey = string.format("%s_%s", DATA_STORE_NAME, userId)
	local profile = nil
	local retries = 0

	while not profile and retries < 3 do
		local success, result = pcall(function()
			return ProfileStore:LoadProfileAsync(profileKey)
		end)
		if success then
			profile = result
		else
			retries += 1
			task.wait(1)
		end
	end

	if not profile then
		return false, "Failed to load profile"
	end

	if not profile:IsActive() then
		return false, "Profile not active (player may be online in another server)"
	end

	profile:Reconcile()
	sanitize(profile.Data)

	local snapshot = deepCopy(profile.Data)
	local success, err = pcall(callback, profile.Data)

	if not success then
		restoreInto(profile.Data, snapshot)
		pcall(function()
			profile:Release()
		end)
		return false, err
	end

	enforceMonotonic(snapshot, profile.Data)
	sanitize(profile.Data)
	applyMuscleStat(profile.Data)

	pcall(function()
		profile:Save()
	end)

	DataCache[userId] = deepCopy(stripProfile(profile.Data))

	pcall(function()
		profile:Release()
	end)

	return true, "updated"
end

function DataManager:RemoveFromLeaderboards(userId)
	if not userId then
		return false, "Invalid userId"
	end

	local leaderboards = workspace:FindFirstChild("leaderboards")
	if not leaderboards then
		return false, "No leaderboards folder found"
	end

	local removed = 0
	local errors = {}

	for _, lb in leaderboards:GetChildren() do
		if not lb:GetAttribute("disabled") then
			local storeName = lb.Name
			local useStringStorage = lb:GetAttribute("UseStringStorage") or false

			local store = useStringStorage and
				DataStoreService:GetDataStore(storeName) or
				DataStoreService:GetOrderedDataStore(storeName)

			local success, err = pcall(function()
				store:RemoveAsync(userId)
			end)

			if success then
				removed += 1
			else
				table.insert(errors, storeName .. ": " .. tostring(err))
			end
			task.wait(0.1)
		end
	end

	return removed, errors
end

function DataManager:ReturnToLeaderboards(userId)
	if not userId then
		return false, "Invalid userId"
	end

	local leaderboards = workspace:FindFirstChild("leaderboards")
	if not leaderboards then
		return false, "No leaderboards folder found"
	end

	local profileData, status = DataManager:GetOfflineProfile(userId)
	if not profileData then
		return false, "Failed to load profile: " .. tostring(status)
	end

	local updateOk = DataManager:UpdateOfflineProfile(userId, function(dt)
		dt.Settings.ShowOnLeaderboards = true
	end)

	if not updateOk then
		return false, "Failed to update ShowOnLeaderboards setting"
	end

	local updatedData = DataManager:GetOfflineProfile(userId)
	if not updatedData then
		return false, "Failed to load updated profile"
	end

	local restored = 0
	local errors = {}

	for _, lb in leaderboards:GetChildren() do
		if not lb:GetAttribute("disabled") then
			local storeName = lb.Name
			local dataName = lb:GetAttribute("DataName")
			local dataParent = lb:GetAttribute("DataParent") or "Stats"
			local useStringStorage = lb:GetAttribute("UseStringStorage") or false
			local reversed = lb:GetAttribute("reversed") or false
			local F2P_Leaderboard = lb:GetAttribute("F2P") or false

			local value = 0
			if dataParent == "Stats" and updatedData.Stats then
				value = updatedData.Stats[dataName] or 0
			elseif updatedData[dataParent] then
				value = updatedData[dataParent][dataName] or 0
			end

			if F2P_Leaderboard and updatedData.Gamepasses then
				local gamepassCount = 0
				for _, v in pairs(updatedData.Gamepasses) do
					if v == true then
						gamepassCount += 1
					end
				end
				if gamepassCount > 1 then
					value = 0
				end
			end

			local store = useStringStorage and
				DataStoreService:GetDataStore(storeName) or
				DataStoreService:GetOrderedDataStore(storeName)

			local success, err = pcall(function()
				if useStringStorage then
					store:SetAsync(userId, tostring(value))
				else
					local numValue = math.floor(math.abs(tonumber(value) or 0)) * ((tonumber(value) or 0) < 0 and -1 or 1)
					if reversed and numValue > 0 then numValue = 0 end
					if not reversed and numValue < 0 then numValue = 0 end
					store:SetAsync(userId, numValue)
				end
			end)

			if success then
				restored += 1
			else
				table.insert(errors, storeName .. ": " .. tostring(err))
			end
			task.wait(0.1)
		end
	end

	return restored, errors
end

Players.PlayerRemoving:Connect(function(player)
	DataManager:UnloadPlayer(player)
end)

game:BindToClose(function()
	DataManager:Shutdown()
end)

startAutoSave()

return DataManager;