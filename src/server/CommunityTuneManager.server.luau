local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local TuneStore = DataStoreService:GetDataStore("CommunityTunes_V1")
local UserPresetStore = DataStoreService:GetDataStore("UserPresets_V1")

local remotes = ReplicatedStorage:WaitForChild("TuningRemotes")
local saveRemote = remotes:WaitForChild("SaveTune")
local loadRemote = remotes:WaitForChild("LoadTune")
local getFeedRemote = remotes:WaitForChild("GetRecentFeed")
local incrementRemote = remotes:WaitForChild("IncrementDownload")

local MasterKey = "Global_Recent_Tunes_V1"
local FeedSize = 40

local InfinitePresetsPass = 12345678
local MaxFreePresets = 3

local function GenerateTuneCode()
	local guid = HttpService:GenerateGUID(false)
	return string.upper(string.sub(string.gsub(guid, "-", ""), 1, 8))
end

saveRemote.OnServerInvoke = function(player, tuneName, bikeModel, locked, settingsData)
	local hasInfinitePass = false
	local passCheckSuccess, ownsPass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, InfinitePresetsPass)
	end)
	if passCheckSuccess and ownsPass then
		hasInfinitePass = true
	end

	local safeBikeName = string.sub(bikeModel, 1, 30)
	local userBikeKey = "User_" .. player.UserId .. "_" .. safeBikeName
	local existingPresets = {}

	if not hasInfinitePass then
		local presetFetchSuccess, presets = pcall(function()
			return UserPresetStore:GetAsync(userBikeKey)
		end)

		if presetFetchSuccess and presets then
			existingPresets = presets
		end

		if #existingPresets >= MaxFreePresets then
			return false, "LimitReached"
		end
	end

	local tuneCode = GenerateTuneCode()

	local tuneData = {
		TuneCode = tuneCode,
		TuneName = tuneName,
		CreatorName = player.Name,
		CreatorId = player.UserId,
		BikeModel = bikeModel,
		Locked = locked,
		Settings = settingsData,
		Downloads = 0
	}

	local success, errorMessage = pcall(function()
		TuneStore:SetAsync(tuneCode, tuneData)

		table.insert(existingPresets, tuneCode)
		UserPresetStore:SetAsync(userBikeKey, existingPresets)

		TuneStore:UpdateAsync(MasterKey, function(oldFeed)
			local feed = oldFeed or {}
			table.insert(feed, 1, tuneData)

			if #feed > FeedSize then
				table.remove(feed, #feed)
			end
			return feed
		end)
	end)

	if success then
		return true, tuneCode
	else
		warn("Save Failed: " .. tostring(errorMessage))
		return false, "Save Failed"
	end
end

getFeedRemote.OnServerInvoke = function(player, currentBikeName)
	local success, feed = pcall(function()
		return TuneStore:GetAsync(MasterKey)
	end)

	if success and feed then
		local filteredFeed = {}
		local seenCodes = {}

		for _, tune in ipairs(feed) do
			if tune.BikeModel == currentBikeName and not seenCodes[tune.TuneCode] then
				seenCodes[tune.TuneCode] = true
				table.insert(filteredFeed, tune)
			end
		end
		return true, filteredFeed
	else
		return false, {}
	end
end

loadRemote.OnServerInvoke = function(player, queryStr)
	local query = string.lower(queryStr)
	local results = {}
	local addedCodes = {}

	local success, exactTune = pcall(function()
		return TuneStore:GetAsync(string.upper(queryStr))
	end)

	if success and exactTune then
		table.insert(results, exactTune)
		addedCodes[exactTune.TuneCode] = true
	end

	local successFeed, feed = pcall(function()
		return TuneStore:GetAsync(MasterKey)
	end)

	if successFeed and feed then
		for _, tune in ipairs(feed) do
			if string.find(string.lower(tune.TuneName), query) and not addedCodes[tune.TuneCode] then
				table.insert(results, tune)
				addedCodes[tune.TuneCode] = true
			end
		end
	end

	if #results > 0 then
		return true, results
	else
		return false, nil
	end
end

incrementRemote.OnServerEvent:Connect(function(player, tuneCode)
	pcall(function()
		local updatedDownloads = 0

		TuneStore:UpdateAsync(string.upper(tuneCode), function(oldData)
			if oldData and oldData.CreatorId ~= player.UserId then
				oldData.Downloads = (oldData.Downloads or 0) + 1
				updatedDownloads = oldData.Downloads
				return oldData
			end
			return oldData
		end)

		if updatedDownloads > 0 then
			TuneStore:UpdateAsync(MasterKey, function(feed)
				if feed then
					for _, tune in ipairs(feed) do
						if tune.TuneCode == string.upper(tuneCode) then
							tune.Downloads = updatedDownloads
							break
						end
					end
				end
				return feed
			end)
		end
	end)
end)

local PersonalStore = DataStoreService:GetDataStore("PersonalTunes_V1")
local savePersonalRemote = remotes:WaitForChild("SavePersonal")
local loadPersonalRemote = remotes:WaitForChild("LoadPersonal")

savePersonalRemote.OnServerEvent:Connect(function(player, bikeModel, tuneData, controlsData)
	local safeBikeName = string.sub(bikeModel, 1, 30)
	local key = player.UserId .. "_" .. safeBikeName
	pcall(function()
		PersonalStore:SetAsync(key, {Tune = tuneData, Controls = controlsData})
	end)
end)

loadPersonalRemote.OnServerInvoke = function(player, bikeModel)
	local safeBikeName = string.sub(bikeModel, 1, 30)
	local success, data = pcall(function()
		return PersonalStore:GetAsync(player.UserId .. "_" .. safeBikeName)
	end)

	if success and data then
		return data.Tune, data.Controls
	end
	return nil, nil
end