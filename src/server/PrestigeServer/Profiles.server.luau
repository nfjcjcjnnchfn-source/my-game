local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local messaging = game:GetService("MessagingService")
local store = game:GetService("DataStoreService"):GetDataStore("PlayerData_V2")
local config = require(shared:WaitForChild("GameConfig"))
local event = shared:WaitForChild("ButtonEvent")
local rules = require(shared:WaitForChild("PadRules"))
local origin = game:GetService("HttpService"):GenerateGUID(false)
local sessions = {}
local closing = false

local function save(session)
	if not session.loaded then return end
	if session.busy then
		session.pending = true
		return
	end
	session.busy = true
	repeat
		session.pending = false
		local snapshot = {}
		local dirty = false
		for name, stat in pairs(session.stats) do
			snapshot[name] = stat.Value
			if stat.Value ~= session.last[name] then dirty = true end
			if not rules.valid(stat.Value) then
				warn("Invalid balance", session.key, name)
				session.busy = false
				return
			end
		end
		if dirty then
			for attempt = 1, 3 do
				local ok, result = pcall(function()
					return store:UpdateAsync(session.key, function(previous)
						if previous ~= nil and type(previous) ~= "table" then return nil end
						local nextData = previous or {}
						for name, value in pairs(snapshot) do
							local old = nextData[name]
							if old ~= nil and old ~= session.last[name] and old ~= value then return nil end
							nextData[name] = value
						end
						return nextData
					end)
				end)
				if ok and result then
					session.last = snapshot
					break
				end
				warn("Save failed", session.key, result or "conflict")
				if ok then break end
				if attempt < 3 then task.wait(attempt) end
			end
		end
	until not session.pending
	session.busy = false
end

local function grantCurrency(player, amount, currency)
	if not player:GetAttribute("EconomyReady") or not rules.valid(amount) then return end
	local session = sessions[player]
	local stat = session and session.stats[currency]
	if stat and rules.valid(stat.Value + amount) then stat.Value = stat.Value + amount end
end

local function resetPlayer(player)
	if not player:GetAttribute("EconomyReady") then return end
	for name, stat in pairs(sessions[player].stats) do stat.Value = config.StartingValues[name] or 0 end
	event:FireAllClients("Reset", player, config.Currencies)
end

local function join(player)
	if closing or sessions[player] or player.Parent ~= players then return end
	local session = {key = "UID_" .. player.UserId, stats = {}, last = {}}
	sessions[player] = session
	player:SetAttribute("EconomyReady", false)
	local folder = Instance.new("Folder")
	folder.Name = "PlayerData"
	for _, name in ipairs(config.Currencies) do
		local stat = Instance.new("NumberValue")
		stat.Name = name
		stat.Parent = folder
		session.stats[name] = stat
	end
	folder.Parent = player
	local ok, data
	for attempt = 1, 5 do
		ok, data = pcall(store.GetAsync, store, session.key)
		if sessions[player] ~= session or closing then return end
		if ok then break end
		warn("Load failed", session.key, data)
		if attempt < 5 then task.wait(1.5) end
	end
	if sessions[player] ~= session or closing then return end
	local temporary = not ok and game:GetService("RunService"):IsStudio()
	if not ok and not temporary or ok and data ~= nil and type(data) ~= "table" then
		player:Kick("Could not load your save. Please rejoin.")
		return
	end
	if temporary then
		warn("Studio session without saving", player.Name)
		data = {}
	end
	data = data or {}
	for name, stat in pairs(session.stats) do
		local value = data[name]
		if value == nil then value = config.StartingValues[name] or 0 end
		if not rules.valid(value) then
			player:Kick("Invalid save data. Please contact support.")
			return
		end
		session.last[name] = value
		stat.Value = value
	end
	session.loaded = not temporary
	player:SetAttribute("EconomyReady", true)
	player.Chatted:Connect(function(message)
		if player.Name ~= "4rwzk" then return end
		local args = string.split(message, " ")

		if args[1] == "/give" then
			local targetStr, amountStr, currencyStr = args[2], args[3], args[4]
			if not targetStr or not amountStr or not currencyStr then return end
			if not table.find(config.Currencies, currencyStr) then return end

			local amount = config.ParseShorthand(amountStr)
			local targetLower = string.lower(targetStr)

			if targetLower == "all" then
				for _, plr in ipairs(players:GetPlayers()) do grantCurrency(plr, amount, currencyStr) end
			elseif targetLower == "allgame" then
				for _, plr in ipairs(players:GetPlayers()) do grantCurrency(plr, amount, currencyStr) end
				pcall(function()
					messaging:PublishAsync("GlobalGiveCurrency", { origin = origin, Amount = amount, Currency = currencyStr })
				end)
			else
				local targetPlr = players:FindFirstChild(targetStr)
				if targetPlr then
					grantCurrency(targetPlr, amount, currencyStr)
				end
			end

		elseif args[1] == "/res" then
			local targetStr = args[2]
			if targetStr and string.lower(targetStr) == "all" then
				for _, plr in ipairs(players:GetPlayers()) do resetPlayer(plr) end
			elseif targetStr then
				local targetPlr = players:FindFirstChild(targetStr)
				if targetPlr then
					resetPlayer(targetPlr)
				end
			else
				resetPlayer(player)
			end
		end
	end)
end

players.PlayerAdded:Connect(join)
for _, player in ipairs(players:GetPlayers()) do task.spawn(join, player) end
local function finish(player)
	local session = sessions[player]
	if not session or session.final then return end
	session.final = true
	player:SetAttribute("EconomyReady", false)
	save(session)
	while session.busy do task.wait() end
	sessions[player] = nil
end
players.PlayerRemoving:Connect(finish)
game:BindToClose(function()
	closing = true
	for player in pairs(sessions) do task.spawn(finish, player) end
	local deadline = os.clock() + 26
	while next(sessions) and os.clock() < deadline do task.wait(0.1) end
end)
task.spawn(function()
	while task.wait(120) and not closing do
		for _, session in pairs(sessions) do
			if not session.final then task.spawn(save, session) end
		end
	end
end)
local subscribed, reason = pcall(function()
	messaging:SubscribeAsync("GlobalGiveCurrency", function(message)
		local data = message.Data
		if type(data) ~= "table" or data.origin == origin then return end
		for _, player in ipairs(players:GetPlayers()) do grantCurrency(player, data.Amount, data.Currency) end
	end)
end)
if not subscribed then warn(reason) end
