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
	[1]={1,1,1,1,1},
	[2]={1.35,1.2,1.15,1.2,1.1},
	[5]={1.85,1.5,1.35,1.5,1.25},
	[10]={2.35,2,1.65,2,1.5}
}
balance.tiers = {
	{{"0","1"},{"360","1"},{"16k","1"},{"30Qa","1"},{"100SxDc","1"}},
	{{"350","5"},{"496","10"},{"129k","10"},{"78.4Qa","10"},{"100SpDc","10"}},
	{{"9.3k","25"},{"14.4k","325"},{"1.03M","100"},{"205Qa","100"},{"100OcDc","100"}},
	{{"52.2k","125"},{"70.5k","1.78k"},{"8.3M","1k"},{"535Qa","1k"},{"100NDc","1k"}},
	{{"441k","625"},{"595k","16.8k"},{"101M","10k"},{"2.12Qi","10k"},{"152Vg","10k"}},
	{{"1.59M","3.12k"},{"2.25M","100k"},{"536M","100k"},{"3.65Qi","100k"},{"39.1UVg","100k"}},
	{{"8.67M","15.6k"},{"13.5M","1M"},{"4.31B","1M"},{"9.53Qi","1M"},{"219UVg","1M"}},
	{{"47M","78.1k"},{"63.5M","10M"},{"34.6B","10M"},{"24.9Qi","10M"},{"1.22DVg","10M"}},
	{{"468M","391k"},{"632M","111M"},{"514B","100M"},{"120Qi","100M"},{"12.7DVg","100M"}},
	{{"1.36B","1.95M"},{"1.93B","1B"},{"2.23T","1B"},{"170Qi","1B"},{"38.4DVg","1B"}},
	{{"7.22B","9.77M"},{"11.2B","10B"},{"18T","10B"},{"444Qi","10B"},{"215DVg","10B"}},
	{{"38.4B","48.8M"},{"51.8B","100B"},{"144T","100B"},{"1.16Sx","100B"},{"1.2TVg","100B"}},
	{{"203B","244M"},{"274B","1T"},{"1.16Qa","1T"},{"3.03Sx","1T"},{"6.73TVg","1T"}},
	{{"1.71T","1.22B"},{"2.42T","10T"},{"14.9Qa","10T"},{"12.7Sx","10T"},{"60.3TVg","10T"}},
	{{"5.64T","6.1B"},{"8.76T","100T"},{"74.8Qa","100T"},{"20.7Sx","100T"},{"211TVg","100T"}},
	{{"29.6T","30.5B"},{"40T","1Qa"},{"601Qa","1Qa"},{"54Sx","1Qa"},{"1.18QaVg","1Qa"}},
	{{"153T","153B"},{"207T","10Qa"},{"4.83Qi","10Qa"},{"141Sx","10Qa"},{"6.61QaVg","10Qa"}},
	{{"1.52Qa","763B"},{"2.15Qa","116Qa"},{"73.8Qi","100Qa"},{"700Sx","100Qa"},{"70.3QaVg","100Qa"}},
	{{"4.12Qa","3.81T"},{"6.4Qa","1Qi"},{"312Qi","1Qi"},{"962Sx","1Qi"},{"207QaVg","1Qi"}},
	{{"21.3Qa","19.1T"},{"28.8Qa","10Qi"},{"2.51Sx","10Qi"},{"2.51Sp","10Qi"},{"1.16QiVg","10Qi"}},
	{{"110Qa","95.4T"},{"148Qa","100Qi"},{"20.1Sx","100Qi"},{"6.56Sp","100Qi"},{"6.49QiVg","100Qi"}},
	{{"567Qa","477T"},{"804Qa","1Sx"},{"162Sx","1Sx"},{"17.1Sp","1Sx"},{"36.3QiVg","1Sx"}},
	{{"4.53Qi","2.38Qa"},{"7.03Qi","10Sx"},{"2.02Sp","10Sx"},{"69.4Sp","10Sx"},{"315QiVg","10Sx"}},
	{{"15Qi","11.9Qa"},{"20.2Qi","100Sx"},{"10.5Sp","100Sx"},{"117Sp","100Sx"},{"1.14SxVg","100Sx"}},
	{{"77.2Qi","59.6Qa"},{"104Qi","1Sp"},{"84Sp","1Sp"},{"306Sp","1Sp"},{"6.37SxVg","1Sp"}},
	{{"398Qi","298Qa"},{"564Qi","10Sp"},{"675Sp","10Sp"},{"798Sp","10Sp"},{"35.6SxVg","10Sp"}},
	{{"3.88Sx","1.49Qi"},{"6.02Sx","120Sp"},{"10.3Oc","100Sp"},{"3.96Oc","100Sp"},{"379SxVg","100Sp"}},
	{{"10.5Sx","7.45Qi"},{"14.2Sx","1Oc"},{"43.6Oc","1Oc"},{"5.45Oc","1Oc"},{"1.12SpVg","1Oc"}},
	{{"72.6Sx","37.3Qi"},{"98Sx","10Oc"},{"473Oc","10Oc"},{"19.2Oc","10Oc"},{"8.44SpVg","10Oc"}},
	{{"0","100Sx"},{"200Sp","100No"},{"1Dc","100No"},{"40No","100No"},{"35SpVg","100Oc"}},
	{{"64.5Oc","10Sp"},{"77.4Oc","100Dc"},{"1UDc","100Dc"},{"40Dc","100Dc"},{"196SpVg","1No"}},
	{{"9.03No","1Oc"},{"10.8No","100UDc"},{"1DDc","100UDc"},{"40UDc","100UDc"},{"1.1OcVg","10No"}},
	{{"1.37Dc","100Oc"},{"1.64Dc","100DDc"},{"1.6TDc","100DDc"},{"64DDc","100DDc"},{"9.82OcVg","100No"}},
	{{"148Dc","10No"},{"178Dc","100TDc"},{"1QaDc","100TDc"},{"40TDc","100TDc"},{"34.4OcVg","1Dc"}},
	{{"20UDc","1Dc"},{"24UDc","100QaDc"},{"1QiDc","100QaDc"},{"40QaDc","100QaDc"},{"192OcVg","10Dc"}},
	{{"2.19DDc","100Dc"},{"2.63DDc","100QiDc"},{"1SxDc","100QiDc"},{"40QiDc","100QiDc"},{"1.08NVg","100Dc"}},
	{{"1.95TDc","10UDc"},{"2.34TDc","100SxDc"},{"1.7SpDc","100SxDc"},{"68SxDc","100SxDc"},{"10.2NVg","1UDc"}},
	{{"451TDc","1DDc"},{"541TDc","100SpDc"},{"1OcDc","100SpDc"},{"40SpDc","100SpDc"},{"33.7NVg","10UDc"}},
	{{"85.8QaDc","100DDc"},{"103QaDc","100OcDc"},{"1NDc","100OcDc"},{"40OcDc","100OcDc"},{"189NVg","100UDc"}},
	{{"11.5QiDc","10TDc"},{"13.8QiDc","100NDc"},{"1Vg","100NDc"},{"40NDc","100NDc"},{"1.06Tg","1DDc"}},
	{{"1.69SxDc","1QaDc"},{"2.03SxDc","100Vg"},{"1UVg","100Vg"},{"40Vg","100Vg"},{"5.92Tg","10DDc"}},
	{{"400SxDc","100QaDc"},{"480SxDc","100UVg"},{"1.6DVg","100UVg"},{"64UVg","100UVg"},{"53Tg","100DDc"}},
	{{"52.1SpDc","10QiDc"},{"62.5SpDc","100DVg"},{"1TVg","100DVg"},{"40DVg","100DVg"},{"185Tg","1TDc"}},
	{{"8.03OcDc","1SxDc"},{"9.64OcDc","100TVg"},{"1QaVg","100TVg"},{"40TVg","100TVg"},{"1.04UTg","10TDc"}},
	{{"1.24NDc","100SxDc"},{"1.49NDc","100QaVg"},{"1QiVg","100QaVg"},{"40QaVg","100QaVg"},{"5.81UTg","100TDc"}},
	{{"230NDc","10SpDc"},{"276NDc","100QiVg"},{"1.7SxVg","100QiVg"},{"68QiVg","100QiVg"},{"55.3UTg","1QaDc"}},
	{{"29.3Vg","1OcDc"},{"35.2Vg","100SxVg"},{"1SpVg","100SxVg"},{"40SxVg","100SxVg"},{"182UTg","10QaDc"}},
	{{"3.17UVg","100OcDc"},{"3.8UVg","100SpVg"},{"1OcVg","100SpVg"},{"40SpVg","100SpVg"},{"1.02DTg","100QaDc"}},
	{{"393UVg","10NDc"},{"472UVg","100OcVg"},{"1.5NVg","100OcVg"},{"60OcVg","100OcVg"},{"8.55DTg","1QiDc"}},
	{{"36.9DVg","1Vg"},{"44.3DVg","100NVg"},{"1Tg","100NVg"},{"40NVg","100NVg"},{"31.9DTg","10QiDc"}},
	{{"3.99TVg","100Vg"},{"4.79TVg","100Tg"},{"1UTg","100Tg"},{"40Tg","100Tg"},{"179DTg","100QiDc"}},
	{{"483TVg","10UVg"},{"580TVg","100UTg"},{"1.4DTg","100UTg"},{"56UTg","100UTg"},{"1.4TTg","1SxDc"}},
}
balance.interval=0.15
balance.hold={[3]=0.35,[4]=0.45,[5]=0.6}
local byPrice={}
for lane=1,5 do
	local last
	for i,row in ipairs(balance.tiers) do
		local item=row[lane]
		item.need=assert(decimal.parse(item[1]))
		item.amount=assert(decimal.parse(item[2]))
		local starter=lane==1 and (i==1 or i==30)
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
	return (player:GetAttribute("HasGamepass_1898474288") and 2 or 1)*(player:GetAttribute("HasGamepass_1899980196") and 5 or 1)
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
	return early,late
end

local ultra={24,48,96,160}
local function encode(multiplier,power)
	while multiplier>2900 do
		multiplier=multiplier*0.5
		power=power+1
	end
	return {math.floor(multiplier*10000+0.5),power}
end

function balance.boosts(stats,pass)
	local factors=table.clone(balance.passes[pass])
	if stats.Prestige~="0" then
		local p,t=growth(stats.Prestige)
		factors[1]=factors[1]*(1.4+2.6*p+4*t)
	end
	if stats.MegaPrestige~="0" then
		local m,t=growth(stats.MegaPrestige)
		factors[1]=factors[1]*(1.75+1.6*m+1.65*t)
		factors[2]=factors[2]*(3.2+9*m+36*t)
	end
	if stats.SuperPrestige~="0" then
		local s,t=growth(stats.SuperPrestige)
		factors[1]=factors[1]*(2+2*s+2*t)
		factors[2]=factors[2]*(3.4+5*s+10*t)
		factors[3]=factors[3]*(4.8+18*s+90*t)
	end
	local power=0
	if stats.UltraPrestige~="0" then
		local x=decades(stats.UltraPrestige)
		local stages=math.min(x,52)/7
		if x>52 then stages=stages+3*(x-52)/(x-28) end
		power=math.floor(stages)
		local fraction=2^(stages-power)
		for lane=1,4 do factors[lane]=factors[lane]*ultra[lane]*fraction end
	end
	for lane=1,5 do
		factors[lane]=encode(factors[lane],lane<5 and power or 0)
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
function balance.payout(pad,stats,pass)
	return balance.reward(pad,balance.boosts(stats,pass))
end
function balance.afford(pad,value,reserve)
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