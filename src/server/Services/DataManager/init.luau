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

local ProfileStore = ProfileService.GetProfileStore(DATA_STORE_NAME, PROFILE_TEMPLATE)
local Profiles = {};
local ProfileKeys = {};
local ProfileReleaseCallbacks = {};
local PlayerConnections = {};

local isStudio = RunService:IsStudio()

local DataCache = {}
local LoadingPlayers = {}
local SaveQueue = {}
local SaveTimers = {}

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

local function stripProfile(profileData)
	return profileData
end

local function copyTemplate()
	local data = {}
	for key, value in pairs(PROFILE_TEMPLATE) do
		if type(value) == "table" then
			data[key] = {}
			for k, v in pairs(value) do
				if type(v) == "table" then
					data[key][k] = {}
					for k2, v2 in pairs(v) do
						data[key][k][k2] = v2
					end
				else
					data[key][k] = v
				end
			end
		else
			data[key] = value
		end
	end
	return data
end

local function saveProfile(player, forceDataStore)
	local profile = Profiles[player]
	if not profile then
		return false
	end

	if profile.IsFake then
		DataCache[player.UserId] = deepCopy(profile.Data)
		if DEBUG then
			print(`[DataManager] Saved fake profile for {player.Name} to cache`)
		end
		return true
	end

	if not profile:IsActive() then
		return false
	end

	local saveSuccess = true
	if forceDataStore then
		saveSuccess = pcall(function()
			profile:Save()
		end)
		if not saveSuccess and DEBUG then
			warn(`[DataManager] profile:Save() failed for {player.Name}`)
		end
	end

	DataCache[player.UserId] = deepCopy(profile.Data)
	if DEBUG then
		print(`[DataManager] Saved profile for {player.Name}`)
	end
	return saveSuccess
end




local function scheduleSave(player)
	if SaveTimers[player] then
		task.cancel(SaveTimers[player])
		SaveTimers[player] = nil
	end

	SaveTimers[player] = task.delay(5, function()
		SaveTimers[player] = nil

		local profile = Profiles[player]
		if not profile or not profile.Data then return end

		DataCache[player.UserId] = deepCopy(profile.Data)

		if not profile.IsFake and type(profile.IsActive) == "function" then
			local ok = pcall(function()
				if profile:IsActive() then
					profile:Save()
				end
			end)
			if not ok and DEBUG then
				warn(`[DataManager] Scheduled save failed for {player.Name}`)
			end
		end
	end)
end

local function cleanupPlayer(player)
	if SaveTimers[player] then
		task.cancel(SaveTimers[player])
		SaveTimers[player] = nil
	end

	if SaveQueue[player] then
		SaveQueue[player] = nil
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

function DataManager:LoadPlayer(player: Player)
	if not player or not player.IsA then
		return nil
	end

	if Profiles[player] then
		if DEBUG then
			print(`[DataManager] Player {player.Name} already loaded`)
		end
		return Profiles[player].Data
	end

	if isStudio and not SAVE_IN_STUDIO then
		if DEBUG then
			print(`[DataManager] Studio mode - using fake profile for: {player.Name}`)
		end

		local fakeProfile = {
			Data = copyTemplate(),
			IsActive = true,
			AddUserId = function() end,
			Reconcile = function() end,
			ListenToRelease = function() end,
			Release = function() end,
			IsFake = true,
			Player = player,
		}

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




	if isStudio and DataCache[player.UserId] then
		if DEBUG then
			print(`[DataManager] Loading from cache for: {player.Name}`)
		end

		local cachedData = deepCopy(DataCache[player.UserId])
		local fakeProfile = {
			Data = cachedData,
			IsActive = true,
			AddUserId = function() end,
			Reconcile = function() end,
			ListenToRelease = function() end,
			Release = function(self)
				if DEBUG then
					print(`[DataManager] Saving cached data for {player.Name}`)
				end
				DataCache[player.UserId] = deepCopy(self.Data)
			end,
			IsFake = true,
			Player = player,
		}
		Profiles[player] = fakeProfile
		cleanupPlayer(player)
		return cachedData
	end

	if LoadingPlayers[player.UserId] then
		if DEBUG then
			print(`[DataManager] Player {player.Name} already loading, waiting...`)
		end

		local timeout = 10
		local start = tick()
		while LoadingPlayers[player.UserId] and (tick() - start) < timeout do
			task.wait(0.1)
		end


		if isStudio and DataCache[player.UserId] then
			local cachedData = deepCopy(DataCache[player.UserId])
			local fakeProfile = {
				Data = cachedData,
				IsActive = true,
				AddUserId = function() end,
				Reconcile = function() end,
				ListenToRelease = function() end,
				Release = function(self)
					if DEBUG then
						print(`[DataManager] Saving cached data for {player.Name}`)
					end
					DataCache[player.UserId] = deepCopy(self.Data)
				end,
				IsFake = true,
				Player = player,
			}
			Profiles[player] = fakeProfile
			cleanupPlayer(player)
			return cachedData
		end
	end

	LoadingPlayers[player.UserId] = true

	local profileKey = string.format("%s_%s", DATA_STORE_NAME, player.UserId)

	if DEBUG then
		print(`[DataManager] Loading profile for: {player.Name} ({player.UserId})`)
	end

	local profile = nil
	local loadStart = tick()
	local timeout = 10
	local retries = 0
	local maxRetries = 3

	while not profile and (tick() - loadStart) < timeout and retries < maxRetries do
		local success, result = pcall(function()
			return ProfileStore:LoadProfileAsync(profileKey)
		end)

		if success then
			profile = result
		else
			retries = retries + 1
			if DEBUG then
				warn(`[DataManager] Load attempt {retries} failed for {player.Name}`)
			end
			task.wait(0.5)
		end

		if not profile then
			task.wait(0.1)
		end
	end

	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile()

		if profile:IsActive() then
			Profiles[player] = profile
			ProfileKeys[player] = profileKey

			DataCache[player.UserId] = deepCopy(profile.Data)

			LoadingPlayers[player.UserId] = nil

			local function onRelease()
				if DEBUG then
					print(`[DataManager] Profile {player.Name} released`)
				end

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
		else
			LoadingPlayers[player.UserId] = nil
			player:Kick("Data already loaded at another server.")
			cleanupPlayer(player)
			return nil
		end
	else
		LoadingPlayers[player.UserId] = nil
		warn(`[DataManager] CRITICAL: Failed to load profile for {player.Name} ({player.UserId}) after {maxRetries} retries.`)
		cleanupPlayer(player)
		player:Kick("Не удалось загрузить ваши данные. Пожалуйста, зайдите снова через минуту.")
		return nil
	end
end

function DataManager:UnloadPlayer(player)
	if not player then
		return
	end

	if DEBUG then
		print(`[DataManager] Unloading {player.Name}`)
	end

	local profile = Profiles[player]
	if profile then
		if profile.IsFake then
			profile.Data = deepCopy(profile.Data)
			DataCache[player.UserId] = deepCopy(profile.Data)
			if DEBUG then
				print(`[DataManager] Saved fake profile data for {player.Name}`)
			end
		else
			profile:Release()
		end

		Profiles[player] = nil
		ProfileKeys[player] = nil

		if ProfileReleaseCallbacks[player] then
			ProfileReleaseCallbacks[player] = nil
		end
	else
		if DEBUG then
			warn(`[DataManager] Attempted to unload {player.Name}, but profile not found.`)
		end
	end

	if DataCache[player.UserId] and not (profile and profile.IsFake) then
		DataCache[player.UserId] = nil
		if DEBUG then
			print(`[DataManager] Removed {player.Name} from cache`)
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

	if DEBUG then
		warn(`[DataManager] Data for {player.Name} not found.`)
	end
	return nil
end

function DataManager:UpdatePlayerData(player, callback)
	if not player or not callback then
		return false
	end

	local profile = Profiles[player]
	if not profile or not profile.Data then
		if DEBUG then
			warn(`[DataManager] Cannot update data for {player.Name}: profile not found.`)
		end
		return false
	end

	local oldData = deepCopy(profile.Data)

	local success, err = pcall(function()
		callback(profile.Data)
	end)

	if not success then
		if DEBUG then
			warn(`[DataManager] Callback error updating data for {player.Name}: {err}`)
		end
		profile.Data = oldData
		return false
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		for _, Stat in leaderstats:GetChildren() do
			if profile.Data.leaderstats and profile.Data.leaderstats[Stat.Name] ~= nil then
				pcall(function()
					Stat.Value = profile.Data.leaderstats[Stat.Name]
				end)
			end
		end
	end

	DataCache[player.UserId] = deepCopy(profile.Data)

	local remoteEvent = game:GetService("ReplicatedStorage"):FindFirstChild("RemoteEvent")
	if remoteEvent then
		pcall(function()
			remoteEvent:FireClient(player, "UpdateLocalData", profile.Data)
		end)
	end

	scheduleSave(player)

	return true
end

function DataManager:ForceSave(player)
	if not player then
		return false
	end

	if SaveTimers[player] then
		task.cancel(SaveTimers[player])
		SaveTimers[player] = nil
	end

	return saveProfile(player, true)
end

function DataManager:ForceSaveAll()
	if DEBUG then
		print("[DataManager] Force saving all profiles")
	end

	local successCount = 0
	for player, _ in pairs(Profiles) do
		if saveProfile(player, true) then
			successCount = successCount + 1
		end
	end

	if DEBUG then
		print(`[DataManager] Saved {successCount} profiles`)
	end

	return successCount
end



function DataManager:Shutdown()
	if DEBUG then
		print("[DataManager] Shutting down...")
	end

	for _, timer in pairs(SaveTimers) do
		task.cancel(timer)
	end
	SaveTimers = {}

	local pending = 0

	for player, profile in pairs(Profiles) do
		if profile and not profile.IsFake then
			pending += 1
			task.spawn(function()
				pcall(function()
					profile:Release()
				end)
				pending -= 1
			end)
		end
	end

	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end

	if pending > 0 then
		warn(`[DataManager] Shutdown timeout, {pending} profiles may be unsaved`)
	end

	for _, connection in pairs(PlayerConnections) do
		connection:Disconnect()
	end

	Profiles = {}
	ProfileKeys = {}
	DataCache = {}
	LoadingPlayers = {}
	SaveTimers = {}
	ProfileReleaseCallbacks = {}
	SaveQueue = {}
	PlayerConnections = {}

	if DEBUG then
		print("[DataManager] Shutdown complete")
	end
end

function DataManager:GetCacheSize()
	local size = 0
	for _ in pairs(DataCache) do
		size = size + 1
	end
	return size
end

function DataManager:ClearCache()
	if DEBUG then
		print("[DataManager] Clearing cache")
	end
	DataCache = {}
end

function DataManager:GetPlayerCount()
	local count = 0
	for _ in pairs(Profiles) do
		count = count + 1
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
	if not userId then return nil, "Invalid userId" end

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
			retries = retries + 1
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
	if not userId or not callback then return false, "Invalid arguments" end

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
			retries = retries + 1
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

	pcall(function() profile:Save() end)
	profile:Release()

	DataCache[userId] = deepCopy(stripProfile(profile.Data))

	return true, "updated"
end

function DataManager:RemoveFromLeaderboards(userId)
	if not userId then return false, "Invalid userId" end

	local DataStoreService = game:GetService("DataStoreService")
	local leaderboards = workspace:FindFirstChild("leaderboards")
	if not leaderboards then return false, "No leaderboards folder found" end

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
				removed = removed + 1
			else
				table.insert(errors, storeName .. ": " .. tostring(err))
			end
			task.wait(0.1)
		end
	end

	return removed, errors
end

function DataManager:ReturnToLeaderboards(userId)
	if not userId then return false, "Invalid userId" end

	local DataStoreService = game:GetService("DataStoreService")
	local leaderboards = workspace:FindFirstChild("leaderboards")
	if not leaderboards then return false, "No leaderboards folder found" end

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
						gamepassCount = gamepassCount + 1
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
				restored = restored + 1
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

return DataManager;