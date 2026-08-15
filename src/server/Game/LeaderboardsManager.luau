local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")

local leaderboards_storage = workspace:WaitForChild("leaderboards")
local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local lbs_events = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Leaderboards")

local DataModule = require(Services:WaitForChild("DataManager"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local CoreLeaderboardEvent = lbs_events:WaitForChild("Update")

local LbdsManager = {}

do
	local ok = pcall(function()
		return PhysicsService:IsCollisionGroupRegistered("Leaderboards")
	end)
	if not ok or not PhysicsService:IsCollisionGroupRegistered("Leaderboards") then
		pcall(function()
			PhysicsService:RegisterCollisionGroup("Leaderboards")
		end)
	end
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable("Leaderboards", "Leaderboards", false)
	end)
end

local activePlayers = {}
local playersExiting = {}
local nameCache = {}
local trackedLeaderboards = {}
local lastKnownData = {}

local SAVE_INTERVAL = 60
local SAVE_DELAY_BETWEEN_PLAYERS = 0.5
local UPDATE_DELAY_BETWEEN_LBS = 0.5
local SAVE_MAX_ATTEMPTS = 3
local DATASTORE_PREFIX = "LBDv3_"

local function numberToStorageString(value)
	if value == nil then return "0" end
	if type(value) == "string" then return value end
	local num = tonumber(value)
	if not num then return "0" end
	return tostring(num)
end

local function formatBigNumber(value)
	local str = tostring(value)
	local num = tonumber(str)
	if num then
		if math.abs(num) < 1e15 then
			return ClientDataStorage.AddComas(math.floor(num))
		end
		if math.abs(num) >= 1e15 then
			local formatted = string.format("%.0f", num)
			return ClientDataStorage.AddComas(tonumber(formatted))
		end
	end
	local mantissa, exponent = str:match("^([%d%.]+)[eE]%+?(%d+)$")
	if mantissa and exponent then
		local mant = tonumber(mantissa) or 0
		local exp = tonumber(exponent) or 0
		local mantStr = tostring(mant)
		local intPart, decPart = mantStr:match("^(%d+)%.?(%d*)$")
		if not intPart then
			intPart = "0"
			decPart = mantStr:gsub("^0%.", "")
		end
		decPart = decPart or ""
		local zerosToAdd = exp - #decPart
		if zerosToAdd >= 0 then
			local fullNumber = intPart .. decPart .. string.rep("0", zerosToAdd)
			fullNumber = fullNumber:gsub("^0+", "")
			if fullNumber == "" then fullNumber = "0" end
			local fullNum = tonumber(fullNumber)
			if fullNum and fullNum ~= math.huge then
				return ClientDataStorage.AddComas(fullNum)
			end
		else
			local fullNumber = intPart .. decPart:sub(1, exp)
			fullNumber = fullNumber:gsub("^0+", "")
			if fullNumber == "" then fullNumber = "0" end
			local fullNum = tonumber(fullNumber)
			if fullNum and fullNum ~= math.huge then
				return ClientDataStorage.AddComas(fullNum)
			end
		end
	end
	return str
end

local function resolveValue(playerData, data_name, reversed, F2P_Leaderboard)
	if not playerData or not playerData.Settings or not playerData.Settings.ShowOnLeaderboards then
		return nil
	end

	local value = playerData.Stats and playerData.Stats[data_name]
	local numValue = tonumber(value) or 0

	if F2P_Leaderboard then
		local gamepassCount = 0
		if playerData.Gamepasses then
			for _, hasPass in pairs(playerData.Gamepasses) do
				if hasPass == true then
					gamepassCount += 1
				end
			end
		end
		if gamepassCount > 1 then
			numValue = 0
		end
	end

	if reversed then
		if numValue >= 0 then
			numValue = 0
		end
	else
		if numValue <= 0 then
			numValue = 0
		end
	end

	return numValue
end

local function computeIndex(numValue)
	if numValue == 0 then
		return 0
	end

	local absValue = math.abs(numValue)
	local indexValue

	if absValue <= 9e15 then
		indexValue = numValue
	else
		local log10 = math.log10(absValue)
		local exponent = math.floor(log10)
		local mantissa = 10 ^ (log10 - exponent)
		indexValue = exponent * 1e15 + mantissa * 1e14
		if numValue < 0 then
			indexValue = -indexValue
		end
		indexValue = math.clamp(indexValue, -8.9e18, 8.9e18)
	end

	return math.floor(indexValue)
end

local function writeStores(userId, store_name, numValue)
	local indexStore = DataStoreService:GetOrderedDataStore(store_name .. "_SortIndex")
	local dataStore = DataStoreService:GetDataStore(store_name .. "_Data")
	local strValue = numberToStorageString(numValue)
	local indexValue = computeIndex(numValue)

	for attempt = 1, SAVE_MAX_ATTEMPTS do
		local ok1 = pcall(function()
			dataStore:SetAsync(tostring(userId), strValue)
		end)
		local ok2 = pcall(function()
			indexStore:SetAsync(tostring(userId), indexValue)
		end)

		if ok1 and ok2 then
			return true
		end

		warn(("[LeaderboardsManager] Save attempt %d failed for %s on %s"):format(attempt, tostring(userId), store_name))
		task.wait(2)
	end

	return false
end

local function GetStoredPlayers(store_name, reversed, maxEntries)
	maxEntries = maxEntries or 100
	local players = {}
	local indexStore = DataStoreService:GetOrderedDataStore(store_name .. "_SortIndex")
	local dataStore = DataStoreService:GetDataStore(store_name .. "_Data")

	local success, pages = pcall(function()
		return indexStore:GetSortedAsync(not reversed, maxEntries)
	end)

	if not success or not pages then return {} end

	local currentPage = pages:GetCurrentPage()
	local fetchThreads = {}

	for _, entry in ipairs(currentPage) do
		if #players >= maxEntries then break end
		local userId = tonumber(entry.key)
		if not userId or userId == 4030396350 or userId == 11365317834 then continue end

		table.insert(fetchThreads, task.spawn(function()
			local ok, value = pcall(function()
				return dataStore:GetAsync(tostring(userId))
			end)
			if ok and value and type(value) == "string" then
				local numValue = tonumber(value) or 0
				if (reversed and numValue < 0) or (not reversed and numValue > 0) then
					table.insert(players, {
						UserId = userId,
						RawValue = value
					})
				end
			end
		end))
	end

	while #fetchThreads > 0 do
		task.wait(0.05)
		for i = #fetchThreads, 1, -1 do
			if coroutine.status(fetchThreads[i]) == "dead" then
				table.remove(fetchThreads, i)
			end
		end
	end

	return players
end

local function savePlayerData(player, data_name, store_name, reversed, F2P_Leaderboard)
	if not player or not player.IsA then return end
	if not player.Parent then return end

	local playerData = DataModule:GetPlayerData(player)
	if playerData then
		lastKnownData[player.UserId] = {
			Stats = playerData.Stats,
			Settings = playerData.Settings,
			Gamepasses = playerData.Gamepasses,
		}
	end

	local numValue = resolveValue(playerData, data_name, reversed, F2P_Leaderboard)
	if numValue == nil then
		writeStores(player.UserId, store_name, 0)
		return
	end

	writeStores(player.UserId, store_name, numValue)
end

local function saveExitingPlayer(userId, data_name, store_name, reversed, F2P_Leaderboard)
	local cached = lastKnownData[userId]
	if not cached then return end

	local numValue = resolveValue(cached, data_name, reversed, F2P_Leaderboard)
	if numValue == nil then
		writeStores(userId, store_name, 0)
		return
	end

	writeStores(userId, store_name, numValue)
end

local function LoadPlace(lead_bord, UserId)
	local PlaceChar = lead_bord:WaitForChild("char")
	if not PlaceChar then return end
	local Success, Desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(UserId)
	end)
	if not Success then
		local AttIndx = 0
		repeat
			task.wait(0.25)
			AttIndx += 1
			Success, Desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserIdAsync(UserId)
			end)
		until Success or AttIndx >= 10
	end
	if Success then
		PlaceChar:WaitForChild("Humanoid"):ApplyDescription(Desc)
		local CharAnim = PlaceChar:FindFirstChildOfClass("Animation")
		for _, itm in PlaceChar:GetDescendants() do
			if itm:IsA("BasePart") then
				PhysicsService:SetPartCollisionGroup(itm, "Leaderboards")
			end
		end
		if CharAnim then
			local Animator = PlaceChar:WaitForChild("Humanoid"):FindFirstChildOfClass("Animator")
			if Animator then
				Animator:LoadAnimation(CharAnim):Play()
			end
		end
		local Atti = lead_bord:WaitForChild("BBGui"):Clone()
		Atti.Parent = PlaceChar:WaitForChild("Head")
		local success, name = pcall(function()
			return Players:GetNameFromUserIdAsync(UserId)
		end)
		if success then
			Atti.NameTxt.Text = name
		else
			Atti.NameTxt.Text = "[Unknown]"
		end
	end
end

local nameQueue = {}
local processingNames = false

local function processNameQueue()
	if processingNames then return end
	processingNames = true

	while #nameQueue > 0 do
		local item = table.remove(nameQueue, 1)
		local userId = item.userId
		local callback = item.callback

		if nameCache[userId] then
			callback(nameCache[userId])
			task.wait(0.05)
		else
			local success = false
			local name = "[Unknown]"
			local attempts = 0

			while not success and attempts < 3 do
				attempts += 1
				local ok, result = pcall(function()
					return Players:GetNameFromUserIdAsync(userId)
				end)
				if ok then
					success = true
					name = result
					nameCache[userId] = name
				else
					if attempts < 3 then
						task.wait(0.5)
					end
				end
			end

			callback(name)
			task.wait(0.05)
		end
	end

	processingNames = false
end

local function getPlayerName(userId, callback)
	if nameCache[userId] then
		callback(nameCache[userId])
		return
	end

	table.insert(nameQueue, {
		userId = userId,
		callback = callback
	})

	task.spawn(processNameQueue)
end

local function updateSingleLeaderboard(Leaderboard)
	local lb_part = Leaderboard:WaitForChild("Leaderboard")
	local Lb_Screen = lb_part:WaitForChild("SurfaceGui")
	local ScFrame = Lb_Screen:WaitForChild("ScrollingFrame")
	local Template = ScFrame:WaitForChild("Sample")
	Template.Visible = false

	local reversed = Leaderboard:GetAttribute("reversed") or false
	local storeName = DATASTORE_PREFIX .. Leaderboard.Name
	local maxEntries = Leaderboard:GetAttribute("MaxEntries") or 100
	local ServerPlrs = {}

	local storedPlayers = GetStoredPlayers(storeName, reversed, maxEntries)

	for _, itm in ScFrame:GetChildren() do
		if itm:IsA("Frame") and itm.Name ~= "Sample" then
			itm:Destroy()
		end
	end

	if storedPlayers[1] then
		task.spawn(function()
			LoadPlace(Leaderboard, storedPlayers[1].UserId)
		end)
	end

	for rank, data in ipairs(storedPlayers) do
		task.spawn(function()
			getPlayerName(data.UserId, function(playerName)
				local clonedTemplate = Template:Clone()
				clonedTemplate.Name = "Template_" .. rank
				clonedTemplate.PNo.Text = rank
				clonedTemplate.PName.Text = playerName

				local rawValue = data.RawValue or "0"
				local displayText = ""
				if Leaderboard:GetAttribute("time_format") then
					local numVal = tonumber(rawValue) or 0
					displayText = ClientDataStorage.FormatTime(numVal)
				else
					displayText = formatBigNumber(rawValue)
				end
				clonedTemplate.PValue.Text = displayText
				clonedTemplate.Visible = true
				clonedTemplate.LayoutOrder = rank
				clonedTemplate.Parent = ScFrame

				local player = Players:GetPlayerByUserId(data.UserId)
				if player then
					CoreLeaderboardEvent:FireClient(player, rank, Leaderboard, displayText)
					ServerPlrs[player.UserId] = true
					if rank == 1 then
						local badgeId = ClientDataStorage.BadgeID[storeName]
						if badgeId and not BadgeService:UserHasBadgeAsync(player.UserId, badgeId) then
							pcall(function()
								BadgeService:AwardBadgeAsync(player.UserId, badgeId)
							end)
						end
					end
				end
			end)
		end)
	end

	for _, plr in Players:GetPlayers() do
		if not ServerPlrs[plr.UserId] then
			CoreLeaderboardEvent:FireClient(plr, false, Leaderboard)
		end
	end
end

local lbUpdateQueue = {}
local lbUpdateBusy = false

local function processLBQueue()
	if lbUpdateBusy then return end
	lbUpdateBusy = true
	while #lbUpdateQueue > 0 do
		local lb = table.remove(lbUpdateQueue, 1)
		if lb and lb.Parent then
			pcall(updateSingleLeaderboard, lb)
		end
		task.wait(UPDATE_DELAY_BETWEEN_LBS)
	end
	lbUpdateBusy = false
end

local function queueLBUpdate(lb)
	for _, queued in ipairs(lbUpdateQueue) do
		if queued == lb then return end
	end
	table.insert(lbUpdateQueue, lb)
	task.spawn(processLBQueue)
end

local function saveAllForLeaderboard(lb)
	local dataName = lb:GetAttribute("DataName")
	local storeName = DATASTORE_PREFIX .. lb.Name
	local reversed = lb:GetAttribute("reversed") or false
	local F2P_Leaderboard = lb:GetAttribute("F2P") or false

	for _, player in Players:GetPlayers() do
		if player and activePlayers[player.UserId] and not playersExiting[player.UserId] then
			savePlayerData(player, dataName, storeName, reversed, F2P_Leaderboard)
			task.wait(SAVE_DELAY_BETWEEN_PLAYERS)
		end
	end
end

local function onPlayerAdded(player)
	player:WaitForChild("leaderstats", 15)
	activePlayers[player.UserId] = true
	playersExiting[player.UserId] = nil

	for _, lb in ipairs(trackedLeaderboards) do
		local dataName = lb:GetAttribute("DataName")
		local storeName = DATASTORE_PREFIX .. lb.Name
		local reversed = lb:GetAttribute("reversed") or false
		local F2P_Leaderboard = lb:GetAttribute("F2P") or false
		savePlayerData(player, dataName, storeName, reversed, F2P_Leaderboard)
		task.wait(0.1)
	end
end

local function onPlayerRemoving(player)
	playersExiting[player.UserId] = true
	activePlayers[player.UserId] = nil

	local data = DataModule:GetPlayerData(player)
	if data then
		lastKnownData[player.UserId] = {
			Stats = data.Stats,
			Settings = data.Settings,
			Gamepasses = data.Gamepasses,
		}
	end

	for _, lb in ipairs(trackedLeaderboards) do
		local dataName = lb:GetAttribute("DataName")
		local storeName = DATASTORE_PREFIX .. lb.Name
		local reversed = lb:GetAttribute("reversed") or false
		local F2P_Leaderboard = lb:GetAttribute("F2P") or false
		saveExitingPlayer(player.UserId, dataName, storeName, reversed, F2P_Leaderboard)
	end

	lastKnownData[player.UserId] = nil
end

function LbdsManager:Init()
	task.wait(1)

	local lbList = {}
	for _, lb in leaderboards_storage:GetChildren() do
		if lb:GetAttribute("disabled") then continue end
		table.insert(lbList, lb)
	end
	table.sort(lbList, function(a, b)
		return a.Name < b.Name
	end)

	trackedLeaderboards = lbList

	for _, player in Players:GetPlayers() do
		activePlayers[player.UserId] = true
		playersExiting[player.UserId] = nil
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, lb in ipairs(lbList) do
		queueLBUpdate(lb)
		task.wait(0.1)
	end

	task.spawn(function()
		while task.wait(SAVE_INTERVAL) do
			for _, lb in ipairs(trackedLeaderboards) do
				saveAllForLeaderboard(lb)
			end
		end
	end)

	task.spawn(function()
		while task.wait(120) do
			for _, lb in ipairs(trackedLeaderboards) do
				queueLBUpdate(lb)
			end
		end
	end)
end

return LbdsManager