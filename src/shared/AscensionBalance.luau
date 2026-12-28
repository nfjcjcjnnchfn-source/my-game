local shared = game:GetService("ReplicatedStorage")
local decimal = require(shared:WaitForChild("AscensionDecimal"))
local config = require(shared:WaitForChild("GameConfig"))
local balance = {}
balance.worldPortal = "ToWorld2"
balance.finalPortal = ""
balance.world = {
	{"Cash","500Qi"},
	{"Prestige","100Oc"},
	{"MegaPrestige","10Oc"},
	{"SuperPrestige","10Oc"}
}
balance.passes = {
	[1] = {1,1,1,1,1},
	[2] = {2,1.25,1.15,1.2,1.1},
	[5] = {5,1.75,1.5,1.8,1.4},
	[6] = {6,2,1.65,2,1.5}
}
balance.tiers = {
	{{"0","1"},{"115","1"},{"25k","2"},{"20Qa","5"},{"95SxDc","1"}},
	{{"50","5"},{"350","10"},{"100k","20"},{"55Qa","40"},{"95SpDc","10"}},
	{{"2k","30"},{"10k","350"},{"1M","200"},{"150Qa","400"},{"95OcDc","100"}},
	{{"25k","175"},{"50k","2k"},{"8M","2k"},{"525Qa","4k"},{"95NDc","1k"}},
	{{"250k","900"},{"425k","17.5k"},{"95M","20k"},{"2Qi","40k"},{"145Vg","10k"}},
	{{"1.5M","4.5k"},{"2M","100k"},{"525M","200k"},{"3.5Qi","400k"},{"37.5UVg","100k"}},
	{{"8.5M","22.5k"},{"12.5M","1M"},{"4.25B","2M"},{"9.5Qi","4M"},{"210UVg","1M"}},
	{{"45M","105k"},{"60M","10M"},{"35B","20M"},{"25Qi","40M"},{"1.15DVg","10M"}},
	{{"450M","525k"},{"625M","110M"},{"500B","200M"},{"120Qi","400M"},{"12DVg","100M"}},
	{{"1.35B","2.5M"},{"1.9B","1B"},{"2.25T","2B"},{"170Qi","4B"},{"36.5DVg","1B"}},
	{{"7B","12.5M"},{"11B","10B"},{"17.5T","15B"},{"450Qi","20B"},{"205DVg","10B"}},
	{{"37.5B","62.5M"},{"50B","100B"},{"140T","150B"},{"1.15Sx","200B"},{"1.15TVg","100B"}},
	{{"200B","310M"},{"275B","1T"},{"1.15Qa","1.5T"},{"3Sx","2T"},{"6.5TVg","1T"}},
	{{"1.65T","1.5B"},{"2.25T","10T"},{"15Qa","15T"},{"12.5Sx","20T"},{"57.5TVg","10T"}},
	{{"5.5T","7.5B"},{"8.5T","100T"},{"75Qa","150T"},{"20Sx","200T"},{"200TVg","100T"}},
	{{"30T","40B"},{"40T","1Qa"},{"600Qa","1.05Qa"},{"55Sx","2Qa"},{"1.15QaVg","1Qa"}},
	{{"150T","200B"},{"200T","10Qa"},{"4.75Qi","10.5Qa"},{"140Sx","20Qa"},{"6.25QaVg","10Qa"}},
	{{"1.5Qa","950B"},{"2.15Qa","115Qa"},{"75Qi","105Qa"},{"700Sx","200Qa"},{"67.5QaVg","100Qa"}},
	{{"4Qa","5T"},{"6.25Qa","1Qi"},{"310Qi","1.05Qi"},{"950Sx","1.25Qi"},{"195QaVg","1Qi"}},
	{{"21Qa","25T"},{"27.5Qa","10Qi"},{"2.5Sx","10.5Qi"},{"2.5Sp","12.5Qi"},{"1.1QiVg","10Qi"}},
	{{"105Qa","125T"},{"145Qa","100Qi"},{"20Sx","105Qi"},{"6.5Sp","125Qi"},{"6.25QiVg","100Qi"}},
	{{"550Qa","625T"},{"800Qa","1Sx"},{"160Sx","1.05Sx"},{"17.5Sp","1.25Sx"},{"35QiVg","1Sx"}},
	{{"4.5Qi","3Qa"},{"7Qi","10Sx"},{"2Sp","10.5Sx"},{"70Sp","12.5Sx"},{"300QiVg","10Sx"}},
	{{"15Qi","15Qa"},{"20Qi","100Sx"},{"10.5Sp","105Sx"},{"115Sp","125Sx"},{"1.1SxVg","100Sx"}},
	{{"75Qi","75Qa"},{"105Qi","1Sp"},{"85Sp","1.05Sp"},{"300Sp","1.25Sp"},{"6SxVg","1Sp"}},
	{{"400Qi","375Qa"},{"550Qi","10Sp"},{"675Sp","10.5Sp"},{"800Sp","12.5Sp"},{"35SxVg","10Sp"}},
	{{"3.75Sx","1.85Qi"},{"6Sx","120Sp"},{"10Oc","105Sp"},{"4Oc","125Sp"},{"360SxVg","100Sp"}},
	{{"10Sx","9Qi"},{"14Sx","1Oc"},{"45Oc","1.05Oc"},{"5.5Oc","1.25Oc"},{"1.05SpVg","1Oc"}},
	{{"70Sx","45Qi"},{"85Sx","10Oc"},{"375Oc","10.5Oc"},{"19Oc","12.5Oc"},{"8SpVg","10Oc"}},
	{{"150Sx","200Qi"},{"225Sx","100Oc"},{"15Dc","105No"},{"5UDc","125UDc"},{"35SpVg","100Oc"}},
	{{"1Sp","2Sx"},{"1.5Sp","1No"},{"750UDc","115Dc"},{"250TDc","50QaDc"},{"185SpVg","1No"}},
	{{"25Sp","100Sx"},{"35Sp","25No"},{"85QaDc","100UDc"},{"10QiDc","25QiDc"},{"1.05OcVg","10No"}},
	{{"2Oc","100Sp"},{"2.75Oc","50Dc"},{"115SxDc","125DDc"},{"1.25SxDc","105SxDc"},{"9.5OcVg","100No"}},
	{{"6No","100Oc"},{"8.25No","250UDc"},{"5SpDc","105TDc"},{"15OcDc","15SpDc"},{"32.5OcVg","1Dc"}},
	{{"15Dc","125No"},{"20Dc","1.5TDc"},{"15OcDc","115QaDc"},{"2.5NDc","750SpDc"},{"180OcVg","10Dc"}},
	{{"30UDc","150Dc"},{"40UDc","5QaDc"},{"1NDc","100QiDc"},{"25Vg","125OcDc"},{"1.05NVg","100Dc"}},
	{{"60DDc","75UDc"},{"80DDc","25QiDc"},{"35NDc","110SxDc"},{"250UVg","7.5NDc"},{"9.75NVg","1UDc"}},
	{{"25TDc","20DDc"},{"35TDc","40SxDc"},{"5Vg","105SpDc"},{"5TVg","1.25Vg"},{"32NVg","10UDc"}},
	{{"9QaDc","5TDc"},{"12.5QaDc","65SpDc"},{"350Vg","125OcDc"},{"150QaVg","85Vg"},{"180NVg","100UDc"}},
	{{"2.5QiDc","1.25QaDc"},{"3.25QiDc","100OcDc"},{"15DVg","100NDc"},{"25SxVg","15UVg"},{"1Tg","1DDc"}},
	{{"425QiDc","250QaDc"},{"575QiDc","150NDc"},{"750DVg","115Vg"},{"1.5OcVg","950UVg"},{"5.5Tg","10DDc"}},
	{{"80SxDc","45QiDc"},{"105SxDc","250Vg"},{"250TVg","105UVg"},{"45NVg","115DVg"},{"50Tg","100DDc"}},
	{{"15SpDc","5SxDc"},{"20SpDc","400UVg"},{"15QiVg","120DVg"},{"2.5Tg","35TVg"},{"175Tg","1TDc"}},
	{{"2.5OcDc","850SxDc"},{"3.5OcDc","625DVg"},{"1.25SxVg","100TVg"},{"65Tg","15QaVg"},{"1UTg","10TDc"}},
	{{"425OcDc","150SpDc"},{"550OcDc","1QaVg"},{"150SpVg","110QaVg"},{"750Tg","5QiVg"},{"5.5UTg","100TDc"}},
	{{"65NDc","20OcDc"},{"90NDc","1.5QiVg"},{"15NVg","105QiVg"},{"5UTg","1.25SxVg"},{"52.5UTg","1QaDc"}},
	{{"10Vg","3NDc"},{"15Vg","2.5SxVg"},{"5Tg","125SxVg"},{"35UTg","550SxVg"},{"175UTg","10QaDc"}},
	{{"1.75UVg","375NDc"},{"2.25UVg","4SpVg"},{"1.5UTg","115SpVg"},{"250UTg","150SpVg"},{"975UTg","100QaDc"}},
	{{"250UVg","40Vg"},{"350UVg","6.25OcVg"},{"105UTg","100OcVg"},{"1.5DTg","65OcVg"},{"8DTg","1QiDc"}},
	{{"35DVg","6UVg"},{"47.5DVg","10NVg"},{"2.5DTg","120NVg"},{"15DTg","15NVg"},{"30DTg","10QiDc"}},
	{{"4.5TVg","600UVg"},{"6.25TVg","15Tg"},{"45DTg","105Tg"},{"105DTg","2.5Tg"},{"170DTg","100QiDc"}},
	{{"575TVg","80DVg"},{"775TVg","25UTg"},{"750DTg","115UTg"},{"5TTg","105UTg"},{"1.35TTg","1SxDc"}},
}
balance.interval=0.15
balance.hold = {[3]=1.05, [4]=1.20, [5]=1.40}
local byPrice={}
for lane=1,5 do
	local last
	for i,row in ipairs(balance.tiers) do
		local item=row[lane]
		item.need=assert(decimal.parse(item[1]))
		item.amount=assert(decimal.parse(item[2]))
		local starter=lane==1 and i==1
		assert((item.need=="0")==starter and item.amount~="0","Invalid reward or price")
		if last then
			assert(starter or decimal.compare(item.need,last.need)>0,"Non-increasing price")
			assert(decimal.compare(item.amount,last.amount)>0,"Non-increasing reward")
			if lane==5 then item.reserve=last.amount end
		end
		if lane==5 then byPrice[decimal.number(item.need)]=item end
		last=item
	end
end
function balance.limit(steps,raw)
	if not decimal.valid(raw) then return 0 end
	local lo,hi=1,#steps
	while lo<=hi do
		local mid=math.floor((lo+hi)/2)
		local item=byPrice[steps[mid].price]
		if item and (not item.reserve or decimal.compare(raw,item.reserve)>=0) then
			lo=mid+1
		else
			hi=mid-1
		end
	end
	return hi>0 and steps[hi].price or 0
end
for _,row in ipairs(balance.world) do row[3] = assert(decimal.parse(row[2])) end
function balance.check(data,row)
	local value = data and data:FindFirstChild(row[1])
	local raw = value and value:GetAttribute("Exact")
	return raw ~= nil and decimal.compare(raw,row[3]) >= 0
end
function balance.meets(data)
	for _,row in ipairs(balance.world) do
		if not balance.check(data,row) then return false end
	end
	return true
end
function balance.pass(player)
	if player:GetAttribute("PassesPaused") or player:GetAttribute("BoostsOff") then return 1 end
	local small = player:GetAttribute("HasGamepass_1898474288") and 1 or 0
	local large = player:GetAttribute("HasGamepass_1899980196") and 4 or 0
	return 1 + small + large
end

balance.recovery = {
	[3] = {factor=1.5, seconds=10},
	[4] = {factor=2, seconds=20},
	[5] = {factor=3, seconds=35}
}

function balance.cashBonus(player)
	if not player or player:GetAttribute("BoostsOff") then return 1 end
	local base = player:GetAttribute("Portal_ToWorld2") and 1.1 or 1
	local deadline = player:GetAttribute("RecoveryUntil")
	if deadline and deadline > workspace:GetServerTimeNow() then
		return base * (player:GetAttribute("RecoveryCash") or 1)
	end
	return base
end

local function decades(raw)
	if raw=="0" then return 0 end
	local count=math.min(12,#raw)
	return math.max(0,#raw-count-6+math.log10(tonumber(raw:sub(1,count))))
end

local function growth(raw)
	local x=decades(raw)
	local early=x/(12+x)
	local late=x*x/(x*x+324)
	return early,late,1.25/(1.25+x)
end

local ultraBonus={0.05,0.06,0.08,0.10}
local ultra={24,48,96,160}
local function resonance(raw)
	if raw=="0" then return 0 end
	local x=decades(raw)
	if x<=6 then return 0.1+0.05*x end
	return math.min(0.6,0.4+(x-6)/30)
end

local function amplify(value,bonus,limit)
	return value+math.min(value,limit)*bonus
end

local function encode(multiplier,power)
	while multiplier>2900 do
		multiplier=multiplier*0.5
		power=power+1
	end
	return {math.floor(multiplier*10000+0.5),power}
end

function balance.boosts(stats,pass,player)
	local factors=table.clone(balance.passes[pass])
	local mega=resonance(stats.MegaPrestige)
	local super=resonance(stats.SuperPrestige)
	local apex=resonance(stats.UltraPrestige)
	if stats.Prestige~="0" then
		local p,t=growth(stats.Prestige)
		local strength=mega+super*0.16+apex*0.10
		factors[1]=factors[1]*amplify(2+4*p+3*t,strength,2.89)
	end
	if stats.MegaPrestige~="0" then
		local m,t,bonus=growth(stats.MegaPrestige)
		factors[1]=factors[1]*amplify((1.75+1.6*m+1.65*t)*(1+bonus*0.08),super*0.10+apex*0.06,2.17)
		factors[2]=factors[2]*amplify((3.2+9*m+36*t)*(1+bonus*0.12),super*0.65+apex*0.25,6.19)
	end
	if stats.SuperPrestige~="0" then
		local s,t,bonus=growth(stats.SuperPrestige)
		factors[1]=factors[1]*amplify((2+2*s+2*t)*(1+bonus*0.06),apex*0.05,2.5)
		factors[2]=factors[2]*amplify((3.4+5*s+10*t)*(1+bonus*0.08),apex*0.12,4.79)
		factors[3]=factors[3]*amplify((4.8+18*s+90*t)*(1+bonus*0.12),apex*0.50,11.23)
	end
	factors[1] = factors[1] * balance.cashBonus(player)
	if stats.SuperPrestige ~= "0" then
		factors[1] = factors[1] * 1.10
		factors[2] = factors[2] * 1.15
		factors[3] = factors[3] * 1.20
	end
	local power=0
	if stats.UltraPrestige~="0" then
		if stats.MegaPrestige == "0" and stats.SuperPrestige == "0" then
			factors[1] = factors[1] * 1.75
		end
		local x=decades(stats.UltraPrestige)
		local stages=math.min(x,52)/7
		if x>52 then stages=stages+3*(x-52)/(x-28) end
		power=math.floor(stages)
		local fraction=2^(stages-power)
		local bonus=1.25/(1.25+math.min(x,52))
		for lane=1,4 do
			factors[lane]=factors[lane]*ultra[lane]*fraction*(1+bonus*ultraBonus[lane])
		end
	end
	for lane=1,5 do
		local ocean = player and not player:GetAttribute('BoostsOff') and player:GetAttribute('OceanFactor'..lane) or 1
		factors[lane]=encode(factors[lane]*ocean,lane<5 and power or 0)
	end
	return factors
end
function balance.reward(pad,factors)
	local factor = factors[pad.lane]
	local value = decimal.scale(pad.amount,factor[1],-4)
	local remaining = factor[2]
	while value and remaining > 0 do
		local shift = math.min(20,remaining)
		value = decimal.scale(value,2^shift,0)
		remaining = remaining-shift
	end
	return value
end
function balance.payout(pad,stats,pass,player)
	return balance.reward(pad,balance.boosts(stats,pass,player))
end
balance.beachNeed=balance.tiers[30][1].need
function balance.afford(pad,value,reserve,pinned)
	if pinned==true and pad.lane==1 and pad.index==30 and pad.world==2 then return true end
	if not value or decimal.compare(value,pad.need)<0 then return false end
	return not pad.reserve or (reserve~=nil and decimal.compare(reserve,pad.reserve)>=0)
end
function balance.allowed(player,pad)
	if pad.world == 2 and not player:GetAttribute("Portal_"..balance.worldPortal) then return false end
	if pad.lane == 5 and pad.index >= #balance.tiers and balance.finalPortal ~= "" then
		return player:GetAttribute("Portal_"..balance.finalPortal) == true
	end
	return true
end
return balance