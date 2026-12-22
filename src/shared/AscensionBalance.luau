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
	[2]={1.75,1.2,1.15,1.2,1.1},
	[5]={3,1.5,1.35,1.5,1.25},
	[10]={5,2,1.65,2,1.5}
}
balance.tiers = {
	{{"0","1"},{"150","1"},{"10","1"},{"4","1"},{"1No","1"}},
	{{"150","5"},{"750","10"},{"100","10"},{"40","10"},{"3Dc","10"}},
	{{"2k","25"},{"3.8k","100"},{"1k","100"},{"400","100"},{"9Dc","100"}},
	{{"9.8k","100"},{"15k","1k"},{"10k","1k"},{"4k","1k"},{"27Dc","1k"}},
	{{"39k","500"},{"75k","10k"},{"100k","10k"},{"40k","10k"},{"60UDc","10k"}},
	{{"200k","2.5k"},{"380k","100k"},{"1M","100k"},{"400k","100k"},{"180UDc","100k"}},
	{{"980k","10k"},{"1.5M","1M"},{"10M","1M"},{"4M","1M"},{"540UDc","1M"}},
	{{"3.9M","50k"},{"7.5M","10M"},{"100M","10M"},{"40M","10M"},{"1.2TDc","10M"}},
	{{"20M","250k"},{"38M","100M"},{"1B","100M"},{"400M","100M"},{"3.6TDc","100M"}},
	{{"98M","1M"},{"150M","1B"},{"10B","1B"},{"4B","1B"},{"10.8TDc","1B"}},
	{{"390M","5M"},{"750M","10B"},{"100B","10B"},{"40B","10B"},{"24QaDc","10B"}},
	{{"2B","25M"},{"3.8B","100B"},{"1T","100B"},{"400B","100B"},{"72QaDc","100B"}},
	{{"9.8B","100M"},{"15B","1T"},{"10T","1T"},{"4T","1T"},{"216QaDc","1T"}},
	{{"39B","500M"},{"75B","10T"},{"100T","10T"},{"40T","10T"},{"48QiDc","10T"}},
	{{"200B","2.5B"},{"380B","100T"},{"1Qa","100T"},{"400T","100T"},{"144QiDc","100T"}},
	{{"980B","10B"},{"1.5T","1Qa"},{"10Qa","1Qa"},{"4Qa","1Qa"},{"432QiDc","1Qa"}},
	{{"3.9T","50B"},{"7.5T","10Qa"},{"100Qa","10Qa"},{"40Qa","10Qa"},{"960SxDc","10Qa"}},
	{{"20T","250B"},{"38T","100Qa"},{"1Qi","100Qa"},{"400Qa","100Qa"},{"2.88SpDc","100Qa"}},
	{{"98T","1T"},{"150T","1Qi"},{"10Qi","1Qi"},{"4Qi","1Qi"},{"8.64SpDc","1Qi"}},
	{{"390T","5T"},{"750T","10Qi"},{"100Qi","10Qi"},{"40Qi","10Qi"},{"19.2OcDc","10Qi"}},
	{{"2Qa","25T"},{"3.8Qa","100Qi"},{"1Sx","100Qi"},{"400Qi","100Qi"},{"57.6OcDc","100Qi"}},
	{{"9.8Qa","100T"},{"15Qa","1Sx"},{"10Sx","1Sx"},{"4Sx","1Sx"},{"172.8OcDc","1Sx"}},
	{{"39Qa","500T"},{"75Qa","10Sx"},{"100Sx","10Sx"},{"40Sx","10Sx"},{"38.4NDc","10Sx"}},
	{{"200Qa","2.5Qa"},{"380Qa","100Sx"},{"1Sp","100Sx"},{"400Sx","100Sx"},{"115.2NDc","100Sx"}},
	{{"980Qa","10Qa"},{"1.5Qi","1Sp"},{"10Sp","1Sp"},{"4Sp","1Sp"},{"7.68Vg","1Sp"}},
	{{"3.9Qi","50Qa"},{"7.5Qi","10Sp"},{"100Sp","10Sp"},{"40Sp","10Sp"},{"23.04Vg","10Sp"}},
	{{"20Qi","250Qa"},{"38Qi","100Sp"},{"1Oc","100Sp"},{"400Sp","100Sp"},{"15.36UVg","100Sp"}},
	{{"98Qi","1Qi"},{"150Qi","1Oc"},{"10Oc","1Oc"},{"4Oc","1Oc"},{"46.08UVg","1Oc"}},
	{{"390Qi","5Qi"},{"750Qi","10Oc"},{"100Oc","10Oc"},{"40Oc","10Oc"},{"30.72DVg","10Oc"}},
	{{"2Sx","25Qi"},{"3.8Sx","100Oc"},{"1.4No","100Oc"},{"500Oc","100Oc"},{"92.16DVg","100Oc"}},
	{{"5.5Sp","10Sx"},{"65Sp","1No"},{"400No","1No"},{"50No","100No"},{"61.44TVg","1No"}},
	{{"18Oc","1Sp"},{"52Oc","10No"},{"8Dc","10No"},{"1Dc","1UDc"},{"184.32TVg","10No"}},
	{{"14No","100Sp"},{"42No","100No"},{"160Dc","100No"},{"20Dc","10DDc"},{"122.88QaVg","100No"}},
	{{"11Dc","10Oc"},{"33Dc","1Dc"},{"3.2UDc","1Dc"},{"400Dc","100TDc"},{"368.64QaVg","1Dc"}},
	{{"9UDc","1No"},{"27UDc","10Dc"},{"64UDc","10Dc"},{"8UDc","100QaDc"},{"24.576QiVg","10Dc"}},
	{{"7.2DDc","100No"},{"21DDc","100Dc"},{"1.3DDc","100Dc"},{"160UDc","1SxDc"},{"73.728QiVg","100Dc"}},
	{{"5.8TDc","10Dc"},{"17TDc","1UDc"},{"26DDc","1UDc"},{"3.2DDc","10SpDc"},{"49.152SxVg","1UDc"}},
	{{"4.6QaDc","1UDc"},{"14QaDc","10UDc"},{"510DDc","10UDc"},{"64DDc","10OcDc"},{"147.456SxVg","10UDc"}},
	{{"1.8QiDc","100UDc"},{"5.5QiDc","100UDc"},{"10TDc","100UDc"},{"1.3TDc","1NDc"},{"98.304SpVg","100UDc"}},
	{{"740QiDc","10DDc"},{"2.2SxDc","1DDc"},{"200TDc","1DDc"},{"26TDc","1Vg"},{"294.912SpVg","1DDc"}},
	{{"300SxDc","1TDc"},{"870SxDc","10DDc"},{"4.1QaDc","10DDc"},{"510TDc","1UVg"},{"196.608OcVg","10DDc"}},
	{{"120SpDc","100TDc"},{"350SpDc","100DDc"},{"82QaDc","100DDc"},{"10QaDc","1DVg"},{"589.824OcVg","100DDc"}},
	{{"47OcDc","10QaDc"},{"140OcDc","1TDc"},{"1.6QiDc","1TDc"},{"200QaDc","1TVg"},{"39.3216NVg","1TDc"}},
	{{"19NDc","1QiDc"},{"56NDc","10TDc"},{"33QiDc","10TDc"},{"4.1QiDc","100TVg"},{"117.9648NVg","10TDc"}},
	{{"7.6Vg","100QiDc"},{"22Vg","100TDc"},{"660QiDc","100TDc"},{"82QiDc","100QaVg"},{"78.6432Tg","100TDc"}},
	{{"3UVg","10SxDc"},{"8.9UVg","1QaDc"},{"13SxDc","1QaDc"},{"1.6SxDc","100QiVg"},{"235.9296Tg","1QaDc"}},
	{{"1.2DVg","1SpDc"},{"3.6DVg","10QaDc"},{"260SxDc","10QaDc"},{"33SxDc","100SxVg"},{"157.2864UTg","10QaDc"}},
	{{"480DVg","100SpDc"},{"1.4TVg","100QaDc"},{"5.2SpDc","100QaDc"},{"660SxDc","10SpVg"},{"471.8592UTg","100QaDc"}},
	{{"190TVg","10OcDc"},{"570TVg","1QiDc"},{"100SpDc","1QiDc"},{"13SpDc","10OcVg"},{"314.5728DTg","1QiDc"}},
	{{"77QaVg","1NDc"},{"230QaVg","10QiDc"},{"2.1OcDc","10QiDc"},{"260SpDc","10NVg"},{"943.7184DTg","10QiDc"}},
	{{"31QiVg","100NDc"},{"91QiVg","100QiDc"},{"42OcDc","100QiDc"},{"5.2OcDc","10Tg"},{"333.447168TTg","100QiDc"}},
	{{"12SxVg","10Vg"},{"37SxVg","1SxDc"},{"840OcDc","1SxDc"},{"100OcDc","5.3UTg"},{"1QaTg","1SxDc"}},
}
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

local function curve(raw,half)
	local x=decades(raw)
	return x/(x+half)
end

local ultra={7,10,14,20}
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
		local p=curve(stats.Prestige,15)
		factors[1]=factors[1]*(1.25+1.85*p)
	end
	if stats.MegaPrestige~="0" then
		local m=curve(stats.MegaPrestige,12)
		factors[1]=factors[1]*(1.45+0.85*m)
		factors[2]=factors[2]*(1.8+5.2*m)
	end
	if stats.SuperPrestige~="0" then
		local s=curve(stats.SuperPrestige,12)
		factors[1]=factors[1]*(1.55+0.8*s)
		factors[2]=factors[2]*(2+2.6*s)
		factors[3]=factors[3]*(2.5+9*s)
	end
	local power=0
	if stats.UltraPrestige~="0" then
		local x=decades(stats.UltraPrestige)
		local stages=math.min(x,52)/4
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
function balance.requirement(lane,raw)
	if lane==3 then return decimal.scale(raw,12,-1) end
	if lane==4 then return decimal.scale(raw,125,-2) end
	return raw
end
function balance.afford(pad,value)
	return decimal.compare(value,pad.need) >= 0
end
function balance.allowed(player,pad)
	if pad.world == 2 and not player:GetAttribute("Portal_"..balance.worldPortal) then return false end
	if pad.lane == 5 and pad.index >= #balance.tiers and balance.finalPortal ~= "" then
		return player:GetAttribute("Portal_"..balance.finalPortal) == true
	end
	return true
end
return balance