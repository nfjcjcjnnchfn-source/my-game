local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local market = game:GetService("MarketplaceService")
local rules = require(shared:WaitForChild("PadRules"))
local balance=require(shared:WaitForChild("AscensionBalance"))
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
		if command == "/on" or command == "/off" then
			player:SetAttribute("BoostsOff",command == "/off")
			if command == "/off" then ledger.stopRecovery(player) end
		end
	end)
	for id in pairs(passes) do
		task.spawn(function()
			for attempt = 1, 3 do
				if sessions[player] ~= session then return end
				local ok, owned = pcall(market.UserOwnsGamePassAsync, market, player.UserId, id)
				if sessions[player] ~= session then return end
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

local function cancel(player,session)
	if session.since then
		event:FireClient(player,"ArcCancel",session.part,nil,session.character)
		session.since=nil
	end
end

local function step(player,session,now)
	local character=player.Character
	local data=player:GetAttribute("EconomyReady") and player:FindFirstChild("PlayerData")
	local part=data and rules.support(character)
	if not data then
		session.nextTick = 0
		session.consumed = false
	end
	if session.character~=character or part~=session.part then
		cancel(player,session)
		session.character=character
		session.part=part
		session.pad=part and rules.read(part)
		session.consumed=false
		session.since=nil
		session.running=false
	end
	local pad=session.pad
	local active=not session.consumed and rules.canUse(data,pad)
	if not active then
		cancel(player,session)
		session.running=false
	elseif pad.reset then
		if not session.since then
			session.since=now
			local duration=balance.hold[pad.lane]
			event:FireClient(player,"ArcStart",part,duration,character,workspace:GetServerTimeNow()+duration)
		end
		if now-session.since>=balance.hold[pad.lane] then
			if ledger.press(player,pad) then
				session.consumed=true
				event:FireClient(player,"MegaBought",part,pad.award,character)
				event:FireAllClients("Reset",player,pad.reset)
			else
				cancel(player,session)
			end
			active=false
			session.since=nil
		end
	elseif now>=session.nextTick then
		local late=session.running and math.clamp(now-session.nextTick,0,0.075) or 0
		local speed = not player:GetAttribute("BoostsOff") and player:GetAttribute("OceanFactor6") or 1
		session.nextTick = now + balance.interval / math.clamp(speed, 1, 1.25) - late
		active=ledger.press(player,pad)
		session.running=active
		if active and pad.cost>0 then event:FireClient(player,"Bought",part) end
	end
	if session.active~=active then
		session.active=active
		player:SetAttribute("IsPressing",active==true)
	end
end

players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in ipairs(players:GetPlayers()) do join(player) end
local nextCheck = 0
game:GetService("RunService").Heartbeat:Connect(function()
	local now = os.clock()
	local regular = now >= nextCheck
	if not regular then return end
	nextCheck=now+0.03
	for player, session in pairs(sessions) do
		local ok, reason = pcall(step, player, session, now, regular)
		if not ok and now >= (session.warnAt or 0) then
			session.warnAt = now + 10
			warn(player.Name, reason)
		end
	end
end)