local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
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

local ProfileStore = ProfileService.GetProfileStore(DATA_STORE_NAME, PROFILE_TEMPLATE)
local Profiles = {};
local ProfileKeys = {};
local ProfileReleaseCallbacks = {};
local PlayerConnections = {};

local isStudio = RunService:IsStudio()

local DataCache = {}
local LoadingPlayers = {}
local Dirty = {}
local AutoSaveStarted = false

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

local function trySave(profile)
	if not profile or profile.IsFake then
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

		warn(("[DataManager] Save attempt %d failed"):format(attempt))
		task.wait(SAVE_RETRY_DELAY)
	end

	return false
end

local function markDirty(player)
	if player then
		Dirty[player] = true
	end
end

local function cleanupPlayer(player)
	if Dirty[player] then
		Dirty[player] = nil
	end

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

local function commitCache(player, profile)
	if not profile or not profile.Data then
		return
	end
	DataCache[player.UserId] = deepCopy(profile.Data)
end

local function saveProfile(player, forceDataStore)
	local profile = Profiles[player]
	if not profile then
		return false
	end

	if profile.IsFake then
		commitCache(player, profile)
		Dirty[player] = nil
		return true
	end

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

local function startAutoSave()
	if AutoSaveStarted then
		return
	end
	AutoSaveStarted = true

	task.spawn(function()
		while task.wait(AUTOSAVE_INTERVAL) do
			for player, profile in pairs(Profiles) do
				if not Dirty[player] then
					continue
				end
				if not profile then
					Dirty[player] = nil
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
					else
						warn("[DataManager] Autosave failed for " .. player.Name)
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

	if isStudio and not SAVE_IN_STUDIO then
		local data = DataCache[player.UserId] and deepCopy(DataCache[player.UserId]) or copyTemplate()
		local fakeProfile = makeFakeProfile(player, data)

		Profiles[player] = fakeProfile
		cleanupPlayer(player)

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
			warn(("[DataManager] Load attempt %d failed for %s"):format(retries, player.Name))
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
		warn(("[DataManager] CRITICAL: Failed to load profile for %s (%d)"):format(player.Name, player.UserId))
		cleanupPlayer(player)
		player:Kick("Failed to load your data. Please rejoin in a minute.")
		return nil
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	if not profile:IsActive() then
		LoadingPlayers[player.UserId] = nil
		player:Kick("Your data is currently in use on another server. Please rejoin.")
		cleanupPlayer(player)
		return nil
	end

	Profiles[player] = profile
	ProfileKeys[player] = profileKey
	DataCache[player.UserId] = deepCopy(profile.Data)
	LoadingPlayers[player.UserId] = nil

	local function onRelease()
		Log(("Profile %s released"):format(player.Name))
		if Profiles[player] then
			Profiles[player] = nil
			ProfileKeys[player] = nil
		end
		cleanupPlayer(player)
	end

	ProfileReleaseCallbacks[player] = onRelease
	profile:ListenToRelease(onRelease)

	if not player:IsDescendantOf(Players) then
		profile:Release()
		return nil
	end

	return profile.Data
end

function DataManager:UnloadPlayer(player)
	if not player then
		return
	end

	local profile = Profiles[player]

	if profile then
		if profile.IsFake then
			commitCache(player, profile)
		else
			commitCache(player, profile)
			pcall(function()
				profile:Release()
			end)
		end

		Profiles[player] = nil
		ProfileKeys[player] = nil

		if ProfileReleaseCallbacks[player] then
			ProfileReleaseCallbacks[player] = nil
		end
	end

	cleanupPlayer(player)
end

function DataManager:GetPlayerData(player)
	if not player then
		return nil
	end

	local profile = Profiles[player]
	if profile and profile.Data then
		return profile.Data
	end

	return nil
end

function DataManager:UpdatePlayerData(player, callback)
	if not player or not callback then
		return false
	end

	local profile = Profiles[player]
	if not profile or not profile.Data then
		warn("[DataManager] Cannot update data for " .. player.Name .. ": profile not found")
		return false
	end

	local oldData = deepCopy(profile.Data)

	local success, err = pcall(function()
		callback(profile.Data)
	end)

	if not success then
		warn("[DataManager] Callback error for " .. player.Name .. ": " .. tostring(err))
		profile.Data = oldData
		return false
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats and profile.Data.leaderstats then
		for _, Stat in leaderstats:GetChildren() do
			local newValue = profile.Data.leaderstats[Stat.Name]
			if newValue ~= nil then
				pcall(function()
					Stat.Value = newValue
				end)
			end
		end
	end

	DataCache[player.UserId] = deepCopy(profile.Data)
	markDirty(player)

	local remoteEvent = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvent")
	if remoteEvent then
		pcall(function()
			remoteEvent:FireClient(player, "UpdateLocalData", profile.Data)
		end)
	end

	return true
end

function DataManager:ForceSave(player)
	if not player then
		return false
	end
	return saveProfile(player, true)
end

function DataManager:ForceSaveAll()
	local successCount = 0
	for player, _ in pairs(Profiles) do
		if saveProfile(player, true) then
			successCount += 1
		end
	end
	return successCount
end

function DataManager:Shutdown()
	Log("Shutting down")

	local pending = 0

	for player, profile in pairs(Profiles) do
		if profile then
			commitCache(player, profile)
			if not profile.IsFake then
				pending += 1
				task.spawn(function()
					pcall(function()
						profile:Release()
					end)
					pending -= 1
				end)
			end
		end
	end

	local deadline = os.clock() + SHUTDOWN_TIMEOUT
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end

	if pending > 0 then
		warn(("[DataManager] Shutdown timeout, %d profiles may be unsaved"):format(pending))
	end

	for _, connection in pairs(PlayerConnections) do
		connection:Disconnect()
	end

	Profiles = {}
	ProfileKeys = {}
	LoadingPlayers = {}
	Dirty = {}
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
	local data = deepCopy(stripProfile(profile.Data))
	profile:Release()
	return data, "loaded"
end

function DataManager:UpdateOfflineProfile(userId, callback)
	if not userId or not callback then
		return false, "Invalid arguments"
	end

	for player, profile in pairs(Profiles) do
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

	local oldData = deepCopy(profile.Data)
	local success, err = pcall(callback, profile.Data)

	if not success then
		profile.Data = oldData
		profile:Release()
		return false, err
	end

	pcall(function()
		profile:Save()
	end)
	profile:Release()

	DataCache[userId] = deepCopy(stripProfile(profile.Data))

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