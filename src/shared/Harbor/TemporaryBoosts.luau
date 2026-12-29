local run = game:GetService("RunService")
local config = require(script.Parent:WaitForChild("Config"))
local effects = {}
local potions = setmetatable({}, {__mode="k"})

function effects.grant(player, lane, factor, seconds)
	assert(run:IsServer(), "Server only")
	assert(type(lane)=="number" and config.lanes[lane], "Invalid currency")
	assert(type(factor)=="number" and factor>1 and factor<=100, "Invalid multiplier")
	assert(type(seconds)=="number" and seconds>=1 and seconds<=2592000, "Invalid lifetime")
	if player:GetAttribute("ProfileMode")~="main" or not player:GetAttribute("EconomyReady") then return false end
	local active = potions[player] or {}
	local now = math.floor(workspace:GetServerTimeNow())
	local old = active[lane]
	local deadline = now
	if old and old.finish>now then
		if old.factor~=factor then return false end
		deadline=old.finish
	end
	active[lane]={factor=factor,finish=deadline+math.floor(seconds)}
	potions[player]=active
	player:SetAttribute("PotionRevision",(player:GetAttribute("PotionRevision") or 0)+1)
	return true
end

function effects.resolve(player, data, now)
	local enabled = player:GetAttribute("EconomyReady") and player:GetAttribute("ProfileMode")=="main" and not player:GetAttribute("BoostsOff")
	local harbor = enabled and data and player:GetAttribute("Portal_ToWorld2")
	local totals = harbor and config.factors(data,now) or {1,1,1,1,1,1}
	local active = potions[player]
	local bonuses, deadlines = {}, {}
	for lane=1,5 do
		local factor, finish = 1, math.huge
		if harbor then
			if data.boosts[lane]>now then
				factor=config.routes[lane][8]
				finish=data.boosts[lane]
			end
			if data.bless>now then
				factor=factor*config.blessing[lane]
				finish=math.min(finish,data.bless)
			end
		end
		local potion=active and active[lane]
		if potion and potion.finish<=now then
			active[lane]=nil
		elseif potion and enabled then
			factor=factor*potion.factor
			totals[lane]=totals[lane]*potion.factor
			finish=math.min(finish,potion.finish)
		end
		bonuses[lane]=factor
		deadlines[lane]=finish==math.huge and 0 or finish
	end
	return totals, bonuses, deadlines
end

return effects
