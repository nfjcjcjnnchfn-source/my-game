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

local SAVE_INTERVAL = 120
local UPDATE_INTERVAL = 180
local SAVE_DELAY_BETWEEN_PLAYERS = 0.6
local UPDATE_DELAY_BETWEEN_LBS = 1
local SAVE_MAX_ATTEMPTS = 2
local DATASTORE_PREFIX = "LBDv3_"
local WAIT_TIMEOUT = 5
local DEFAULT_MAX_ENTRIES = 50
local EXACT_FETCH_LIMIT = 5
local REQUEST_INTERVAL = 0.3
local VALUE_CACHE_TTL = 600
local NAME_CACHE_TTL = 3600

local activePlayers = {}
local playersExiting = {}
local trackedLeaderboards = {}
local lastKnownData = {}
local lastWritten = {}
local nameCache = {}
local valueCache = {}
local lastRequest = 0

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

local function Throttle()
	local now = os.clock()
	local wait_for = REQUEST_INTERVAL - (now - lastRequest)
	if wait_for > 0 then
		task.wait(wait_for)
	end
	lastRequest = os.clock()
end

local function numberToStorageString(value)
	if value == nil then return "0" end
	if type(value) == "string" then return value end
	local num = tonumber(value)
	if not num then return "0" end
	return string.format("%.10g", num)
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

local function decodeIndex(indexValue)
	local value = tonumber(indexValue) or 0
	if value == 0 then
		return 0
	end

	local sign = value < 0 and -1 or 1
	local absValue = math.abs(value)

	if absValue <= 9e15 then
		return value
	end

	local exponent = math.floor(absValue / 1e15)
	local mantissa = (absValue - (exponent * 1e15)) / 1e14

	if mantissa < 1 then
		mantissa = 1
	end

	return sign * mantissa * (10 ^ exponent)
end

local function formatBigNumber(value)
	local num = tonumber(value)
	if not num then
		return tostring(value)
	end
	return ClientDataStorage.AddComas(num)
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

local function writeStores(userId, store_name, numValue)
	local key = store_name .. "_" .. tostring(userId)
	local indexValue = computeIndex(numValue)

	if lastWritten[key] == indexValue then
		return true
	end

	local indexStore = DataStoreService:GetOrderedDataStore(store_name .. "_SortIndex")
	local dataStore = DataStoreService:GetDataStore(store_name .. "_Data")
	local strValue = numberToStorageString(numValue)

	for _ = 1, SAVE_MAX_ATTEMPTS do
		Throttle()
		local ok1 = pcall(function()
			dataStore:SetAsync(tostring(userId), strValue)
		end)

		Throttle()
		local ok2 = pcall(function()
			indexStore:SetAsync(tostring(userId), indexValue)
		end)

		if ok1 and ok2 then
			lastWritten[key] = indexValue
			valueCache[key] = { value = numValue, time = os.clock() }
			return true
		end

		task.wait(3)
	end

	return false
end

local function fetchExactValue(store_name, userId)
	local key = store_name .. "_" .. tostring(userId)
	local cached = valueCache[key]

	if cached and (os.clock() - cached.time) < VALUE_CACHE_TTL then
		return cached.value
	end

	local dataStore = DataStoreService:GetDataStore(store_name .. "_Data")

	Throttle()
	local ok, raw = pcall(function()
		return dataStore:GetAsync(tostring(userId))
	end)

	if not ok then
		return nil
	end

	local num = tonumber(raw)
	if not num then
		return nil
	end

	valueCache[key] = { value = num, time = os.clock() }
	return num
end

local function getPlayerName(userId)
	local cached = nameCache[userId]
	if cached and (os.clock() - cached.time) < NAME_CACHE_TTL then
		return cached.name
	end

	local player = Players:GetPlayerByUserId(userId)
	if player then
		nameCache[userId] = { name = player.Name, time = os.clock() }
		return player.Name
	end

	Throttle()
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)

	if ok and type(name) == "string" then
		nameCache[userId] = { name = name, time = os.clock() }
		return name
	end

	return "[Unknown]"
end

local function GetStoredPlayers(store_name, reversed, maxEntries)
	local indexStore = DataStoreService:GetOrderedDataStore(store_name .. "_SortIndex")

	Throttle()
	local success, pages = pcall(function()
		return indexStore:GetSortedAsync(not reversed, math.clamp(maxEntries, 1, 100))
	end)

	if not success or not pages then
		return {}
	end

	local okPage, currentPage = pcall(function()
		return pages:GetCurrentPage()
	end)

	if not okPage or type(currentPage) ~= "table" then
		return {}
	end

	local players = {}

	for _, entry in ipairs(currentPage) do
		if #players >= maxEntries then break end

		local userId = tonumber(entry.key)
		if not userId or userId == 4030396350 or userId == 11365317834 then continue end

		local indexValue = tonumber(entry.value) or 0
		local approx = decodeIndex(indexValue)

		if (reversed and approx < 0) or (not reversed and approx > 0) then
			table.insert(players, {
				UserId = userId,
				Index = indexValue,
				Value = approx,
			})
		end
	end

	return players
end

local function LoadPlace(lead_bord, UserId)
	local PlaceChar = lead_bord:WaitForChild("char", WAIT_TIMEOUT)
	if not PlaceChar then return end

	local humanoid = PlaceChar:WaitForChild("Humanoid", WAIT_TIMEOUT)
	if not humanoid then return end

	Throttle()
	local Success, Desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(UserId)
	end)

	if not Success then
		return
	end

	pcall(function()
		humanoid:ApplyDescription(Desc)
	end)

	for _, itm in PlaceChar:GetDescendants() do
		if itm:IsA("BasePart") then
			pcall(function()
				itm.CollisionGroup = "Leaderboards"
			end)
		end
	end

	local CharAnim = PlaceChar:FindFirstChildOfClass("Animation")
	if CharAnim then
		local Animator = humanoid:FindFirstChildOfClass("Animator")
		if Animator then
			pcall(function()
				Animator:LoadAnimation(CharAnim):Play()
			end)
		end
	end

	local template = lead_bord:FindFirstChild("BBGui")
	local head = PlaceChar:FindFirstChild("Head")
	if template and head then
		local existing = head:FindFirstChild(template.Name)
		if existing then
			existing:Destroy()
		end
		local Atti = template:Clone()
		Atti.Parent = head
		local nameTxt = Atti:FindFirstChild("NameTxt")
		if nameTxt then
			nameTxt.Text = getPlayerName(UserId)
		end
	end
end

local function updateSingleLeaderboard(Leaderboard)
	local lb_part = Leaderboard:FindFirstChild("Leaderboard")
	if not lb_part then return end

	local Lb_Screen = lb_part:FindFirstChildOfClass("SurfaceGui")
	if not Lb_Screen then return end

	local ScFrame = Lb_Screen:FindFirstChild("ScrollingFrame")
	if not ScFrame then return end

	local Template = ScFrame:FindFirstChild("Sample")
	if not Template then return end

	Template.Visible = false

	local reversed = Leaderboard:GetAttribute("reversed") or false
	local storeName = DATASTORE_PREFIX .. Leaderboard.Name
	local maxEntries = Leaderboard:GetAttribute("MaxEntries") or DEFAULT_MAX_ENTRIES
	local timeFormat = Leaderboard:GetAttribute("time_format")
	local ServerPlrs = {}

	local storedPlayers = GetStoredPlayers(storeName, reversed, maxEntries)

	for _, itm in ScFrame:GetChildren() do
		if itm:IsA("Frame") and itm.Name ~= "Sample" then
			itm:Destroy()
		end
	end

	if storedPlayers[1] then
		task.spawn(function()
			pcall(LoadPlace, Leaderboard, storedPlayers[1].UserId)
		end)
	end

	for rank, data in ipairs(storedPlayers) do
		local value = data.Value

		if rank <= EXACT_FETCH_LIMIT then
			local exact = fetchExactValue(storeName, data.UserId)
			if exact then
				value = exact
			end
		end

		local displayText
		if timeFormat then
			displayText = ClientDataStorage.FormatTime(math.floor(value))
		else
			displayText = formatBigNumber(value)
		end

		local playerName = getPlayerName(data.UserId)

		local clonedTemplate = Template:Clone()
		clonedTemplate.Name = "Template_" .. rank
		clonedTemplate.PNo.Text = rank
		clonedTemplate.PName.Text = playerName
		clonedTemplate.PValue.Text = displayText
		clonedTemplate.LayoutOrder = rank
		clonedTemplate.Visible = true
		clonedTemplate.Parent = ScFrame

		local player = Players:GetPlayerByUserId(data.UserId)
		if player then
			CoreLeaderboardEvent:FireClient(player, rank, Leaderboard, displayText)
			ServerPlrs[player.UserId] = true

			if rank == 1 then
				local badgeId = ClientDataStorage.BadgeID[storeName]
				if badgeId then
					task.spawn(function()
						local ok, has = pcall(function()
							return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
						end)
						if ok and not has then
							pcall(function()
								BadgeService:AwardBadgeAsync(player.UserId, badgeId)
							end)
						end
					end)
				end
			end
		end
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

local function savePlayerData(player, data_name, store_name, reversed, F2P_Leaderboard)
	if not player or not player.Parent then return end

	local playerData = DataModule:GetPlayerData(player)
	if playerData then
		lastKnownData[player.UserId] = {
			Stats = playerData.Stats,
			Settings = playerData.Settings,
			Gamepasses = playerData.Gamepasses,
		}
	end

	local numValue = resolveValue(playerData, data_name, reversed, F2P_Leaderboard)
	writeStores(player.UserId, store_name, numValue or 0)
end

local function saveExitingPlayer(userId, data_name, store_name, reversed, F2P_Leaderboard)
	local cached = lastKnownData[userId]
	if not cached then return end

	local numValue = resolveValue(cached, data_name, reversed, F2P_Leaderboard)
	writeStores(userId, store_name, numValue or 0)
end

local function saveAllForLeaderboard(lb)
	local dataName = lb:GetAttribute("DataName")
	if not dataName then return end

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
		if dataName then
			savePlayerData(player, dataName, DATASTORE_PREFIX .. lb.Name, lb:GetAttribute("reversed") or false, lb:GetAttribute("F2P") or false)
			task.wait(0.3)
		end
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
		if dataName then
			saveExitingPlayer(player.UserId, dataName, DATASTORE_PREFIX .. lb.Name, lb:GetAttribute("reversed") or false, lb:GetAttribute("F2P") or false)
		end
	end

	lastKnownData[player.UserId] = nil
end

function LbdsManager:Init()
	task.wait(1)

	local lbList = {}
	for _, lb in leaderboards_storage:GetChildren() do
		if lb:GetAttribute("disabled") then continue end
		if not lb:FindFirstChild("Leaderboard") then continue end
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
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(onPlayerRemoving, player)
	end)

	for _, lb in ipairs(lbList) do
		queueLBUpdate(lb)
	end

	task.spawn(function()
		while task.wait(SAVE_INTERVAL) do
			for _, lb in ipairs(trackedLeaderboards) do
				pcall(saveAllForLeaderboard, lb)
			end
		end
	end)

	task.spawn(function()
		while task.wait(UPDATE_INTERVAL) do
			for _, lb in ipairs(trackedLeaderboards) do
				queueLBUpdate(lb)
			end
		end
	end)
end

return LbdsManager