local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local market = game:GetService("MarketplaceService")
local rules = require(shared:WaitForChild("PadRules"))
local ledger = require(script.Parent:WaitForChild("AscensionLedger"))
local event = shared:WaitForChild("ButtonEvent")
local passes = {[1898474288] = 2, [1899980196] = 5, [1898720210] = 1}
local sessions = {}

local function own(player, id)
	if sessions[player] then player:SetAttribute("HasGamepass_" .. id, true) end
end

local function join(player)
	if sessions[player] then return end
	local session = {nextTick = 0}
	sessions[player] = session
	player.Chatted:Connect(function(message)
		if player.Name ~= "4rwzk" then return end
		local command = message:lower():gsub("%s+", "")
		if command == "/on" or command == "/off" then player:SetAttribute("BoostsOff",command == "/off") end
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

local function step(player,session,now,regular)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not regular and root and session.character == char and session.position == root.Position then return end
	session.position = root and root.Position
	local data = player:FindFirstChild("PlayerData")
	local part = data and player:GetAttribute("EconomyReady") and rules.support(player.Character)
	if session.part ~= part or session.character ~= player.Character then
		session.character = player.Character
		session.part = part
		session.consumed = false
		session.pad = part and rules.read(part)
	end
	if part and not session.pad and now >= (session.retry or 0) then
		session.retry = now+0.25
		session.pad = rules.read(part)
	end
	local pad = session.pad
	local active = not session.consumed and rules.canUse(data,pad)
	if active and (pad.reset or regular and now >= session.nextTick) then
		pad = rules.read(part)
		session.pad = pad
		if not pad or not rules.canUse(data,pad) then return end
		if not pad.reset then session.nextTick = now+0.15 end
		active = ledger.press(player,pad)
		if active and pad.reset then
			session.consumed = true
			event:FireClient(player,"MegaBought",part,pad.award,player.Character)
			event:FireAllClients("Reset",player,pad.reset)
		elseif active and pad.cost > 0 then
			event:FireClient(player,"Bought",part)
		end
	end
	if active ~= session.active then
		session.active = active
		player:SetAttribute("IsPressing",active)
	end
end

players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in ipairs(players:GetPlayers()) do join(player) end
local nextCheck = 0
game:GetService("RunService").Heartbeat:Connect(function()
	local now = os.clock()
	local regular = now >= nextCheck
	if regular then nextCheck = now+0.03 end
	for player, session in pairs(sessions) do
		local ok, reason = pcall(step, player, session, now, regular)
		if not ok and now >= (session.warnAt or 0) then
			session.warnAt = now + 10
			warn(player.Name, reason)
		end
	end
end)