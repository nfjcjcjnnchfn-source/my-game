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
	{{"0","1"},{"150","1"},{"32k","2"},{"22Qa","4"},{"95SxDc","1"}},
	{{"150","5"},{"450","10"},{"129k","20"},{"58Qa","40"},{"95SpDc","10"}},
	{{"3.5k","25"},{"12k","325"},{"1.03M","200"},{"145Qa","400"},{"95OcDc","100"}},
	{{"35k","125"},{"60k","1.78k"},{"8.3M","2k"},{"535Qa","4k"},{"95NDc","1k"}},
	{{"340k","625"},{"540k","16.8k"},{"101M","20k"},{"2.12Qi","40k"},{"144Vg","10k"}},
	{{"1.55M","3.12k"},{"2.25M","100k"},{"536M","200k"},{"3.65Qi","400k"},{"37.1UVg","100k"}},
	{{"8.67M","15.6k"},{"13.5M","1M"},{"4.31B","2M"},{"9.53Qi","4M"},{"208UVg","1M"}},
	{{"47M","78.1k"},{"63.5M","10M"},{"34.6B","20M"},{"24.9Qi","40M"},{"1.16DVg","10M"}},
	{{"468M","391k"},{"632M","111M"},{"514B","200M"},{"120Qi","400M"},{"12.1DVg","100M"}},
	{{"1.36B","1.95M"},{"1.93B","1B"},{"2.23T","2B"},{"170Qi","4B"},{"36.5DVg","1B"}},
	{{"7.22B","9.77M"},{"11.2B","10B"},{"18T","15B"},{"444Qi","20B"},{"204DVg","10B"}},
	{{"38.4B","48.8M"},{"51.8B","100B"},{"144T","150B"},{"1.16Sx","200B"},{"1.14TVg","100B"}},
	{{"203B","244M"},{"274B","1T"},{"1.16Qa","1.5T"},{"3.03Sx","2T"},{"6.39TVg","1T"}},
	{{"1.71T","1.22B"},{"2.42T","10T"},{"14.9Qa","15T"},{"12.7Sx","20T"},{"57.3TVg","10T"}},
	{{"5.64T","6.1B"},{"8.76T","100T"},{"74.8Qa","150T"},{"20.7Sx","200T"},{"200TVg","100T"}},
	{{"29.6T","30.5B"},{"40T","1Qa"},{"601Qa","1.05Qa"},{"54Sx","2Qa"},{"1.12QaVg","1Qa"}},
	{{"153T","153B"},{"207T","10Qa"},{"4.83Qi","10.5Qa"},{"141Sx","20Qa"},{"6.28QaVg","10Qa"}},
	{{"1.52Qa","763B"},{"2.15Qa","116Qa"},{"73.8Qi","105Qa"},{"700Sx","200Qa"},{"66.8QaVg","100Qa"}},
	{{"4.12Qa","3.81T"},{"6.4Qa","1Qi"},{"312Qi","1.05Qi"},{"962Sx","1.25Qi"},{"197QaVg","1Qi"}},
	{{"21.3Qa","19.1T"},{"28.8Qa","10Qi"},{"2.51Sx","10.5Qi"},{"2.51Sp","12.5Qi"},{"1.1QiVg","10Qi"}},
	{{"110Qa","95.4T"},{"148Qa","100Qi"},{"20.1Sx","105Qi"},{"6.56Sp","125Qi"},{"6.17QiVg","100Qi"}},
	{{"567Qa","477T"},{"804Qa","1Sx"},{"162Sx","1.05Sx"},{"17.1Sp","1.25Sx"},{"34.5QiVg","1Sx"}},
	{{"4.53Qi","2.38Qa"},{"7.03Qi","10Sx"},{"2.02Sp","10.5Sx"},{"69.4Sp","12.5Sx"},{"299QiVg","10Sx"}},
	{{"15Qi","11.9Qa"},{"20.2Qi","100Sx"},{"10.5Sp","105Sx"},{"117Sp","125Sx"},{"1.08SxVg","100Sx"}},
	{{"77.2Qi","59.6Qa"},{"104Qi","1Sp"},{"84Sp","1.05Sp"},{"306Sp","1.25Sp"},{"6.05SxVg","1Sp"}},
	{{"398Qi","298Qa"},{"564Qi","10Sp"},{"675Sp","10.5Sp"},{"798Sp","12.5Sp"},{"33.8SxVg","10Sp"}},
	{{"3.88Sx","1.49Qi"},{"6.02Sx","120Sp"},{"10.3Oc","105Sp"},{"3.96Oc","125Sp"},{"360SxVg","100Sp"}},
	{{"10.5Sx","7.45Qi"},{"14.2Sx","1Oc"},{"43.6Oc","1.05Oc"},{"5.45Oc","1.25Oc"},{"1.06SpVg","1Oc"}},
	{{"72.6Sx","37.3Qi"},{"98Sx","10Oc"},{"473Oc","10.5Oc"},{"19.2Oc","12.5Oc"},{"8.02SpVg","10Oc"}},
	{{"150Sx","200Qi"},{"225Sx","100Oc"},{"1.25Dc","105No"},{"48No","105No"},{"33.3SpVg","100Oc"}},
	{{"1Sp","2Sx"},{"1.5Sp","1No"},{"1.25UDc","105Dc"},{"48Dc","105Dc"},{"186SpVg","1No"}},
	{{"25Sp","100Sx"},{"35Sp","25No"},{"1.25DDc","105UDc"},{"79.2UDc","105UDc"},{"1.04OcVg","10No"}},
	{{"2Oc","100Sp"},{"2.8Oc","50Dc"},{"2TDc","105DDc"},{"127DDc","105DDc"},{"9.33OcVg","100No"}},
	{{"6No","100Oc"},{"8.1No","250UDc"},{"1.25QaDc","105TDc"},{"79.2TDc","105TDc"},{"32.7OcVg","1Dc"}},
	{{"15Dc","100No"},{"20.3Dc","1.5TDc"},{"1.25QiDc","105QaDc"},{"79.2QaDc","105QaDc"},{"182OcVg","10Dc"}},
	{{"30UDc","100Dc"},{"40.5UDc","5QaDc"},{"1.25SxDc","105QiDc"},{"79.2QiDc","105QiDc"},{"1.03NVg","100Dc"}},
	{{"60DDc","10UDc"},{"81DDc","25QiDc"},{"2.12SpDc","105SxDc"},{"135SxDc","105SxDc"},{"9.69NVg","1UDc"}},
	{{"25TDc","1DDc"},{"33.8TDc","39.6SxDc"},{"1.25OcDc","105SpDc"},{"79.2SpDc","105SpDc"},{"32NVg","10UDc"}},
	{{"9QaDc","100DDc"},{"12.2QaDc","63SpDc"},{"1.25NDc","105OcDc"},{"79.2OcDc","105OcDc"},{"180NVg","100UDc"}},
	{{"2.1QiDc","10TDc"},{"2.84QiDc","99.5OcDc"},{"1.25Vg","105NDc"},{"79.2NDc","105NDc"},{"1.01Tg","1DDc"}},
	{{"420QiDc","1QaDc"},{"567QiDc","157NDc"},{"1.25UVg","105Vg"},{"79.2Vg","105Vg"},{"5.62Tg","10DDc"}},
	{{"79SxDc","100QaDc"},{"107SxDc","250Vg"},{"2DVg","105UVg"},{"127UVg","105UVg"},{"50.3Tg","100DDc"}},
	{{"14.5SpDc","10QiDc"},{"19.6SpDc","396UVg"},{"1.25TVg","105DVg"},{"79.2DVg","105DVg"},{"176Tg","1TDc"}},
	{{"2.5OcDc","1SxDc"},{"3.38OcDc","630DVg"},{"1.25QaVg","105TVg"},{"79.2TVg","105TVg"},{"988Tg","10TDc"}},
	{{"415OcDc","100SxDc"},{"560OcDc","995TVg"},{"1.25QiVg","105QaVg"},{"79.2QaVg","105QaVg"},{"5.52UTg","100TDc"}},
	{{"66NDc","10SpDc"},{"89.1NDc","1.58QiVg"},{"2.12SxVg","105QiVg"},{"135QiVg","105QiVg"},{"52.5UTg","1QaDc"}},
	{{"10.4Vg","1OcDc"},{"14Vg","2.5SxVg"},{"1.25SpVg","105SxVg"},{"79.2SxVg","105SxVg"},{"173UTg","10QaDc"}},
	{{"1.65UVg","100OcDc"},{"2.23UVg","3.96SpVg"},{"1.25OcVg","105SpVg"},{"79.2SpVg","105SpVg"},{"969UTg","100QaDc"}},
	{{"250UVg","10NDc"},{"338UVg","6.3OcVg"},{"1.87NVg","105OcVg"},{"119OcVg","105OcVg"},{"8.12DTg","1QiDc"}},
	{{"35DVg","1Vg"},{"47.3DVg","9.95NVg"},{"1.25Tg","105NVg"},{"79.2NVg","105NVg"},{"30.3DTg","10QiDc"}},
	{{"4.6TVg","100Vg"},{"6.21TVg","15.8Tg"},{"1.25UTg","105Tg"},{"79.2Tg","105Tg"},{"170DTg","100QiDc"}},
	{{"570TVg","10UVg"},{"770TVg","25UTg"},{"1.75DTg","105UTg"},{"111UTg","105UTg"},{"1.33TTg","1SxDc"}},
}
balance.interval=0.15
balance.hold={[3]=1.20,[4]=1.35,[5]=1.50}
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
	local power=0
	if stats.UltraPrestige~="0" then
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
		local ocean=player and player:GetAttribute('OceanFactor'..lane) or 1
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