local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local market = game:GetService("MarketplaceService")
local rules = require(shared:WaitForChild("PadRules"))
local config = require(shared:WaitForChild("GameConfig"))
local event = shared:WaitForChild("ButtonEvent")
local passes = {[1898474288] = 2, [1899980196] = 5, [1898720210] = 1}
local sessions = {}

local function own(player, id)
	if sessions[player] then player:SetAttribute("HasGamepass_" .. id, true) end
end

local function join(player)
	if sessions[player] then return end
	local session = {nextTick = 0, enabled = true}
	sessions[player] = session
	player.Chatted:Connect(function(message)
		if player.Name ~= "4rwzk" then return end
		local command = message:lower():gsub("%s+", "")
		if command == "/on" or command == "/off" then session.enabled = command == "/on" end
	end)
	for id in pairs(passes) do
		task.spawn(function()
			for attempt = 1, 3 do
				if sessions[player] ~= session then return end
				local ok, owned = pcall(market.UserOwnsGamePassAsync, market, player.UserId, id)
				if ok then
					if owned then own(player, id) end
					return
				end
				task.wait(attempt * 2)
			end
		end)
	end
end

market.PromptGamePassPurchaseFinished:Connect(function(player, id, paid)
	if paid and passes[id] then own(player, id) end
end)

local function award(player, session, data, pad, part)
	local stats = {}
	for _, name in ipairs(config.Currencies) do
		local stat = data:FindFirstChild(name)
		if not stat or not rules.valid(stat.Value) then return false end
		stats[name] = stat.Value
	end
	local gain = pad.earn * config.GetMultiplier(pad.award, stats)
	if session.enabled then
		for id, factor in pairs(passes) do
			if player:GetAttribute("HasGamepass_" .. id) then gain = gain * factor end
		end
	end
	local total = stats[pad.award] + gain
	if not rules.valid(total) or total <= stats[pad.award] then return false end
	if pad.cost > 0 then data[pad.source].Value = stats[pad.source] - pad.cost end
	if pad.reset then
		for _, currency in ipairs(pad.reset) do data[currency].Value = 0 end
	end
	data[pad.award].Value = total
	if pad.reset then
		event:FireClient(player, "MegaBought", part, pad.award)
		event:FireAllClients("Reset", player, pad.reset)
	elseif pad.cost > 0 then
		event:FireClient(player, "Bought", part)
	end
	return true
end

local function step(player, session, now)
	local data = player:FindFirstChild("PlayerData")
	local part = player:GetAttribute("EconomyReady") and rules.support(player.Character)
	local pad = part and rules.read(part)
	local active = rules.canUse(data, pad)
	if active and now >= session.nextTick then
		session.nextTick = now + 0.15
		active = award(player, session, data, pad, part)
	end
	if active ~= session.active then
		session.active = active
		player:SetAttribute("IsPressing", active)
	end
end

players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in ipairs(players:GetPlayers()) do join(player) end
local nextCheck = 0
game:GetService("RunService").Heartbeat:Connect(function()
	local now = os.clock()
	if now < nextCheck then return end
	nextCheck = now + 0.03
	for player, session in pairs(sessions) do
		local ok, reason = pcall(step, player, session, now)
		if not ok and now >= (session.warnAt or 0) then
			session.warnAt = now + 10
			warn(player.Name, reason)
		end
	end
end)
