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
	{{"0","1","0"},{"150","1","175"},{"10","1","30"},{"4","1","9"},{"1No","1","1.5No"}},
	{{"150","5","175"},{"750","10","875"},{"100","10","310"},{"40","10","92"},{"3Dc","10","4.5Dc"}},
	{{"2k","25","2.38k"},{"3.8k","100","4.54k"},{"1k","100","3.28k"},{"400","100","992"},{"9Dc","100","15Dc"}},
	{{"9.8k","100","11.8k"},{"15k","1k","18.3k"},{"10k","1k","34.7k"},{"4k","1k","10.6k"},{"27Dc","1k","49.5Dc"}},
	{{"39k","500","48k"},{"75k","10k","93.8k"},{"100k","10k","365k"},{"40k","10k","114k"},{"60UDc","10k","120UDc"}},
	{{"200k","2.5k","256k"},{"380k","100k","502k"},{"1M","100k","4.07M"},{"400k","100k","1.28M"},{"180UDc","100k","398UDc"}},
	{{"980k","10k","1.3M"},{"1.5M","1M","2.09M"},{"10M","1M","44.9M"},{"4M","1M","14.3M"},{"540UDc","1M","1.31DDc"}},
	{{"3.9M","50k","5.38M"},{"7.5M","10M","11M"},{"100M","10M","491M"},{"40M","10M","158M"},{"1.2TDc","10M","3.17TDc"}},
	{{"20M","250k","28.6M"},{"38M","100M","58.1M"},{"1B","100M","5.33B"},{"400M","100M","1.73B"},{"3.6TDc","100M","10.3TDc"}},
	{{"98M","1M","145M"},{"150M","1B","240M"},{"10B","1B","57.5B"},{"4B","1B","18.8B"},{"10.8TDc","1B","33.1TDc"}},
	{{"390M","5M","607M"},{"750M","10B","1.29B"},{"100B","10B","638B"},{"40B","10B","204B"},{"24QaDc","10B","77QaDc"}},
	{{"2B","25M","3.27B"},{"3.8B","100B","7.03B"},{"1T","100B","7T"},{"400B","100B","2.19T"},{"72QaDc","100B","241QaDc"}},
	{{"9.8B","100M","16.8B"},{"15B","1T","29.6B"},{"10T","1T","76.3T"},{"4T","1T","23.5T"},{"216QaDc","1T","755QaDc"}},
	{{"39B","500M","69.7B"},{"75B","10T","158B"},{"100T","10T","825T"},{"40T","10T","250T"},{"48QiDc","10T","175QiDc"}},
	{{"200B","2.5B","373B"},{"380B","100T","846B"},{"1Qa","100T","8.88Qa"},{"400T","100T","2.66Qa"},{"144QiDc","100T","545QiDc"}},
	{{"980B","10B","1.9T"},{"1.5T","1Qa","3.53T"},{"10Qa","1Qa","95Qa"},{"4Qa","1Qa","28.2Qa"},{"432QiDc","1Qa","1.7SxDc"}},
	{{"3.9T","50B","7.87T"},{"7.5T","10Qa","18.6T"},{"100Qa","10Qa","1.01Qi"},{"40Qa","10Qa","297Qa"},{"960SxDc","10Qa","3.91SpDc"}},
	{{"20T","250B","41.9T"},{"38T","100Qa","98.8T"},{"1Qi","100Qa","10.8Qi"},{"400Qa","100Qa","3.13Qi"},{"2.88SpDc","100Qa","12.1SpDc"}},
	{{"98T","1T","213T"},{"150T","1Qi","409T"},{"10Qi","1Qi","114Qi"},{"4Qi","1Qi","32.8Qi"},{"8.64SpDc","1Qi","37.6SpDc"}},
	{{"390T","5T","878T"},{"750T","10Qi","2.14Qa"},{"100Qi","10Qi","1.2Sx"},{"40Qi","10Qi","344Qi"},{"19.2OcDc","10Qi","86.4OcDc"}},
	{{"2Qa","25T","4.69Qa"},{"3.8Qa","100Qi","11.5Qa"},{"1Sx","100Qi","12.7Sx"},{"400Qi","100Qi","3.64Sx"},{"57.6OcDc","100Qi","263OcDc"}},
	{{"9.8Qa","100T","23.9Qa"},{"15Qa","1Sx","48.3Qa"},{"10Sx","1Sx","134Sx"},{"4Sx","1Sx","38.5Sx"},{"172.8OcDc","1Sx","802OcDc"}},
	{{"39Qa","500T","98.8Qa"},{"75Qa","10Sx","255Qa"},{"100Sx","10Sx","1.42Sp"},{"40Sx","10Sx","405Sx"},{"38.4NDc","10Sx","181NDc"}},
	{{"200Qa","2.5Qa","526Qa"},{"380Qa","100Sx","1.36Qi"},{"1Sp","100Sx","14.9Sp"},{"400Sx","100Sx","4.26Sp"},{"115.2NDc","100Sx","550NDc"}},
	{{"980Qa","10Qa","2.67Qi"},{"1.5Qi","1Sp","5.65Qi"},{"10Sp","1Sp","156Sp"},{"4Sp","1Sp","44.6Sp"},{"7.68Vg","1Sp","37.2Vg"}},
	{{"3.9Qi","50Qa","11Qi"},{"7.5Qi","10Sp","29.6Qi"},{"100Sp","10Sp","1.63Oc"},{"40Sp","10Sp","467Sp"},{"23.04Vg","10Sp","113Vg"}},
	{{"20Qi","250Qa","58.2Qi"},{"38Qi","100Sp","157Qi"},{"1Oc","100Sp","17.1Oc"},{"400Sp","100Sp","4.87Oc"},{"15.36UVg","100Sp","76.6UVg"}},
	{{"98Qi","1Qi","295Qi"},{"150Qi","1Oc","648Qi"},{"10Oc","1Oc","178Oc"},{"4Oc","1Oc","50.8Oc"},{"46.08UVg","1Oc","233UVg"}},
	{{"390Qi","5Qi","1.21Sx"},{"750Qi","10Oc","3.38Sx"},{"100Oc","10Oc","1.85No"},{"40Oc","10Oc","528Oc"},{"30.72DVg","10Oc","157DVg"}},
	{{"2Sx","25Qi","6.83Sx"},{"3.8Sx","100Oc","18.7Sx"},{"1.4No","100Oc","28No"},{"500Oc","100Oc","7.17No"},{"92.16DVg","100Oc","480DVg"}},
	{{"5.5Sp","10Sx","20.5Sp"},{"65Sp","1No","347Sp"},{"400No","1No","8.6Dc"},{"50No","100No","773No"},{"61.44TVg","1No","325TVg"}},
	{{"18Oc","1Sp","72.9Oc"},{"52Oc","10No","299Oc"},{"8Dc","10No","184Dc"},{"1Dc","1UDc","16.6Dc"},{"184.32TVg","10No","991TVg"}},
	{{"14No","100Sp","61.1No"},{"42No","100No","259No"},{"160Dc","100No","3.92UDc"},{"20Dc","10DDc","355Dc"},{"122.88QaVg","100No","671QaVg"}},
	{{"11Dc","10Oc","51.5Dc"},{"33Dc","1Dc","217Dc"},{"3.2UDc","1Dc","83.2UDc"},{"400Dc","100TDc","7.55UDc"},{"368.64QaVg","1Dc","2.04QiVg"}},
	{{"9UDc","1No","45UDc"},{"27UDc","10Dc","189UDc"},{"64UDc","10Dc","1.76DDc"},{"8UDc","100QaDc","160UDc"},{"24.576QiVg","10Dc","138QiVg"}},
	{{"7.2DDc","100No","38.7DDc"},{"21DDc","100Dc","160DDc"},{"1.3DDc","100Dc","38.2DDc"},{"160UDc","1SxDc","3.4DDc"},{"73.728QiVg","100Dc","420QiVg"}},
	{{"5.8TDc","10Dc","33.4TDc"},{"17TDc","1UDc","140TDc"},{"26DDc","1UDc","813DDc"},{"3.2DDc","10SpDc","72DDc"},{"49.152SxVg","1UDc","284SxVg"}},
	{{"4.6QaDc","1UDc","28.2QaDc"},{"14QaDc","10UDc","124QaDc"},{"510DDc","10UDc","16.9TDc"},{"64DDc","10OcDc","1.52TDc"},{"147.456SxVg","10UDc","864SxVg"}},
	{{"1.8QiDc","100UDc","11.7QiDc"},{"5.5QiDc","100UDc","52.3QiDc"},{"10TDc","100UDc","350TDc"},{"1.3TDc","1NDc","32.5TDc"},{"98.304SpVg","100UDc","584SpVg"}},
	{{"740QiDc","10DDc","5.09SxDc"},{"2.2SxDc","1DDc","22.3SxDc"},{"200TDc","1DDc","7.38QaDc"},{"26TDc","1Vg","683TDc"},{"294.912SpVg","1DDc","1.77OcVg"}},
	{{"300SxDc","1TDc","2.18SpDc"},{"870SxDc","10DDc","9.35SpDc"},{"4.1QaDc","10DDc","159QaDc"},{"510TDc","1UVg","14QaDc"},{"196.608OcVg","10DDc","1.2NVg"}},
	{{"120SpDc","100TDc","915SpDc"},{"350SpDc","100DDc","3.98OcDc"},{"82QaDc","100DDc","3.33QiDc"},{"10QaDc","1DVg","288QaDc"},{"589.824OcVg","100DDc","3.64NVg"}},
	{{"47OcDc","10QaDc","376OcDc"},{"140OcDc","1TDc","1.68NDc"},{"1.6QiDc","1TDc","68QiDc"},{"200QaDc","1TVg","6QiDc"},{"39.3216NVg","1TDc","246NVg"}},
	{{"19NDc","1QiDc","160NDc"},{"56NDc","10TDc","709NDc"},{"33QiDc","10TDc","1.47SxDc"},{"4.1QiDc","100TVg","128QiDc"},{"117.9648NVg","10TDc","745NVg"}},
	{{"7.6Vg","100QiDc","67.6Vg"},{"22Vg","100TDc","293Vg"},{"660QiDc","100TDc","30.6SxDc"},{"82QiDc","100QaVg","2.64SxDc"},{"78.6432Tg","100TDc","502Tg"}},
	{{"3UVg","10SxDc","28UVg"},{"8.9UVg","1QaDc","125UVg"},{"13SxDc","1QaDc","628SxDc"},{"1.6SxDc","100QiVg","53.3SxDc"},{"235.9296Tg","1QaDc","1.52UTg"}},
	{{"1.2DVg","1SpDc","11.7DVg"},{"3.6DVg","10QaDc","52.8DVg"},{"260SxDc","10QaDc","13.1SpDc"},{"33SxDc","100SxVg","1.14SpDc"},{"157.2864UTg","10QaDc","1.03DTg"}},
	{{"480DVg","100SpDc","4.91TVg"},{"1.4TVg","100QaDc","21.5TVg"},{"5.2SpDc","100QaDc","272SpDc"},{"660SxDc","10SpVg","23.5SpDc"},{"471.8592UTg","100QaDc","3.11DTg"}},
	{{"190TVg","10OcDc","2.03QaVg"},{"570TVg","1QiDc","9.12QaVg"},{"100SpDc","1QiDc","5.42OcDc"},{"13SpDc","10OcVg","477SpDc"},{"314.5728DTg","1QiDc","2.1TTg"}},
	{{"77QaVg","1NDc","856QaVg"},{"230QaVg","10QiDc","3.83QiVg"},{"2.1OcDc","10QiDc","118OcDc"},{"260SpDc","10NVg","9.82OcDc"},{"943.7184DTg","10QiDc","6.36TTg"}},
	{{"31QiVg","100NDc","358QiVg"},{"91QiVg","100QiDc","1.58SxVg"},{"42OcDc","100QiDc","2.44NDc"},{"5.2OcDc","10Tg","202OcDc"},{"333.447168TTg","100QiDc","2.27QaTg"}},
	{{"12SxVg","10Vg","144SxVg"},{"37SxVg","1SxDc","666SxVg"},{"840OcDc","1SxDc","50.4NDc"},{"100OcDc","5.3UTg","4NDc"},{"1QaTg","1SxDc","6.88QaTg"}},
}
local prices={{},{},{},{},{}}
local previous={}
for _,row in ipairs(balance.tiers) do
	for lane,entry in ipairs(row) do
		local base=assert(decimal.parse(entry[1]))
		local cost=assert(decimal.parse(entry[3]))
		assert(not prices[lane][base] and (not previous[lane] or decimal.compare(cost,previous[lane])>0),"Invalid price progression")
		prices[lane][base]=cost
		previous[lane]=cost
	end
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
	return prices[lane][raw]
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