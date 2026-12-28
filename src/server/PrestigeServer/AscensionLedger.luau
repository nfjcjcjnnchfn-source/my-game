local shared = game:GetService("ReplicatedStorage")
local config = require(shared:WaitForChild("GameConfig"))
local decimal = require(shared:WaitForChild("AscensionDecimal"))
local balance = require(shared:WaitForChild("AscensionBalance"))
local ledger = {}
local sessions = {}

local function clearRecovery(player, entry)
	entry.limit = nil
	player:SetAttribute("RecoveryUntil", nil)
	player:SetAttribute("RecoveryCash", nil)
end

function ledger.stopRecovery(player)
	local entry = sessions[player]
	if entry then clearRecovery(player, entry) end
end

local function restart(player, entry, lane)
	local boost = balance.recovery[lane]
	local peak = entry.cycle
	entry.cycle = "0"
	clearRecovery(player, entry)
	if not boost or not peak or peak == "0" or player:GetAttribute("BoostsOff") then return end
	local limit = decimal.scale(peak, 5, -1)
	if not limit or limit == "0" then return end
	entry.limit = limit
	player:SetAttribute("RecoveryCash", boost.factor)
	player:SetAttribute("RecoveryUntil", workspace:GetServerTimeNow() + boost.seconds)
end

local function trackCash(player, entry, cash)
	if decimal.compare(cash, entry.cycle) > 0 then entry.cycle = cash end
	if entry.limit and (decimal.compare(cash, entry.limit) >= 0 or balance.cashBonus(player) <= 1.1) then
		clearRecovery(player, entry)
	end
end

local function pin(folder,values,saved)
	local state=saved==true or decimal.compare(values.Cash,balance.beachNeed)>=0
	values.BeachPinned=state
	if folder:GetAttribute("BeachPinned")~=state then folder:SetAttribute("BeachPinned",state) end
end

function ledger.open(player,values)
	local folder = Instance.new("Folder")
	folder.Name = "PlayerData"
	local best = values.CashPeak
	if not decimal.valid(best) or decimal.compare(values.Cash,best) > 0 then best = values.Cash end
	values.CashPeak = best
	folder:SetAttribute("CashPeak",best)
	pin(folder,values,values.BeachPinned)
	local stats = {}
	for _,name in ipairs(config.Currencies) do
		assert(decimal.valid(values[name]),name)
		local stat = Instance.new("NumberValue")
		stat.Name = name
		stat.Value = decimal.number(values[name])
		stat:SetAttribute("Exact",values[name])
		stat.Parent = folder
		stats[name] = stat
	end
	sessions[player] = {folder=folder,stats=stats,values=values,cycle=values.Cash}
	clearRecovery(player, sessions[player])
	folder.Parent = player
end

function ledger.snapshot(player)
	local entry = sessions[player]
	if entry then return table.clone(entry.values) end
end

function ledger.close(player)
	if sessions[player] then clearRecovery(player, sessions[player]) end
	sessions[player] = nil
end

local function checkPortal(player,entry)
	if player:GetAttribute("Portal_"..balance.worldPortal) then return end
	for _,goal in ipairs(balance.world) do
		if decimal.compare(entry.values[goal[1]],goal[3])<0 then return end
	end
	player:SetAttribute("Portal_"..balance.worldPortal,true)
end

local function commit(entry,updates,resetBeach,saved)
	for name,value in pairs(updates) do
		if not entry.stats[name] or not decimal.valid(value) then return false end
	end
	for name,value in pairs(updates) do entry.values[name] = value end
	if updates.Cash and (resetBeach or not entry.values.BeachPinned) then
		pin(entry.folder,entry.values,saved)
	end
	if updates.Cash and decimal.compare(updates.Cash,entry.values.CashPeak) > 0 then
		entry.values.CashPeak = updates.Cash
		entry.folder:SetAttribute("CashPeak",updates.Cash)
	end
	for name,value in pairs(updates) do
		local stat = entry.stats[name]
		stat:SetAttribute("Exact",value)
		stat.Value = decimal.number(value)
	end
	return true
end

function ledger.replace(player,values)
	local entry = assert(sessions[player],"Missing ledger")
	local updates = {}
	for _,name in ipairs(config.Currencies) do
		assert(decimal.valid(values[name]),name)
		updates[name] = values[name]
	end
	local peak = values.CashPeak
	if not peak or decimal.compare(updates.Cash,peak) > 0 then peak = updates.Cash end
	entry.values.CashPeak = peak
	entry.folder:SetAttribute("CashPeak",peak)
	assert(commit(entry,updates,true,values.BeachPinned),"Invalid ledger update")
	clearRecovery(player, entry)
	entry.cycle = updates.Cash
end

function ledger.grant(player,name,amount)
	local entry = sessions[player]
	if not entry or not player:GetAttribute("EconomyReady") or not entry.stats[name] or not decimal.valid(amount) then return false end
	local total = decimal.add(entry.values[name],amount)
	if not total or not commit(entry,{[name]=total}) then return false end
	if name == "Cash" then trackCash(player, entry, total) end
	checkPortal(player,entry)
	return true
end

function ledger.reset(player)
	local entry = sessions[player]
	if not entry or not player:GetAttribute("EconomyReady") then return false end
	entry.values.CashPeak = "0"
	entry.folder:SetAttribute("CashPeak","0")
	local changes = {}
	for _,name in ipairs(config.Currencies) do changes[name] = "0" end
	if not commit(entry,changes,true) then return false end
	clearRecovery(player, entry)
	entry.cycle = "0"
	return true
end

function ledger.press(player,pad)
	local entry = sessions[player]
	if not entry or not player:GetAttribute("EconomyReady") or not balance.allowed(player,pad) then return false end
	local stats = entry.values
	if not balance.afford(pad,stats[pad.source],stats.UltraPrestige,stats.BeachPinned) then return false end
	local gain = balance.payout(pad,stats,balance.pass(player),player)
	if not gain or gain == "0" then return false end
	local total = decimal.add(stats[pad.award],gain)
	if not total then return false end
	local updates = {[pad.award]=total}
	if pad.lane == 2 then
		local left = decimal.sub(stats.Cash,pad.need)
		if not left then return false end
		updates.Cash = left
	elseif pad.reset then
		for _,name in ipairs(pad.reset) do updates[name] = "0" end
	end
	if not commit(entry,updates,pad.reset~=nil) then return false end
	if pad.reset then
		restart(player, entry, pad.lane)
	elseif pad.lane == 1 then
		trackCash(player, entry, total)
	end
	checkPortal(player,entry)
	return true
end
return ledger