local BloodlineData = {}

BloodlineData.Tiers = {
	{ Start = 1000, Rank = "Commoner", Multiplier = 1 },
	{ Start = 50000, Rank = "Sergeant", Multiplier = 5 },
	{ Start = 2000000, Rank = "Lieutenant", Multiplier = 30 },
	{ Start = 300000000, Rank = "Knight", Multiplier = 200 },
	{ Start = 20000000000, Rank = "Baron", Multiplier = 1700 },
	{ Start = 400000000000, Rank = "Count", Multiplier = 15000 },
}

BloodlineData.MaxTier = #BloodlineData.Tiers

BloodlineData.RaceTier = 2
BloodlineData.RaceOrder = { "Angel", "Demon" }
BloodlineData.NoRaceText = "Human"

BloodlineData.PopupTemplate = "Bloodline_Frame"
BloodlineData.PopupLabel = "Bloodline"

local RACES = {
	angel = "Angel",
	demon = "Demon",
}

local SUFFIXES = {
	{ 1e12, "T" },
	{ 1e9, "B" },
	{ 1e6, "M" },
	{ 1e3, "K" },
}

local function Trim(text: string): string
	if not text:find("%.") then
		return text
	end
	local result = text:gsub("0+$", "")
	result = result:gsub("%.$", "")
	return result
end

function BloodlineData.GetTierIndex(index: any): number
	local id = math.floor(tonumber(index) or 1)
	if id < 1 then
		id = 1
	end
	if id > BloodlineData.MaxTier then
		id = BloodlineData.MaxTier
	end
	return id
end

function BloodlineData.GetTier(index: any)
	local id = BloodlineData.GetTierIndex(index)
	return BloodlineData.Tiers[id], id
end

function BloodlineData.GetNextTierIndex(index: any): number
	local id = BloodlineData.GetTierIndex(index)
	if id >= BloodlineData.MaxTier then
		return id
	end
	return id + 1
end

function BloodlineData.GetMultiplier(index: any): number
	local tier = BloodlineData.GetTier(index)
	return tier.Multiplier
end

function BloodlineData.GetRank(index: any): string
	local tier = BloodlineData.GetTier(index)
	return tier.Rank
end

function BloodlineData.GetRace(value: any): string?
	if type(value) ~= "string" then
		return nil
	end

	local key = value:lower():gsub("%s", "")
	return RACES[key]
end

function BloodlineData.CanSelectRace(tierIndex: any, race: any): boolean
	if BloodlineData.GetTierIndex(tierIndex) < BloodlineData.RaceTier then
		return false
	end

	return BloodlineData.GetRace(race) == nil
end

function BloodlineData.Format(value: any): string
	local number = math.floor(tonumber(value) or 0)
	if number < 0 then
		number = 0
	end

	for _, entry in SUFFIXES do
		local threshold = entry[1]
		if number >= threshold then
			local scaled = math.floor((number / threshold) * 100) / 100
			return Trim(string.format("%.2f", scaled)) .. entry[2]
		end
	end

	return tostring(number)
end

function BloodlineData.FormatMultiplier(value: any): string
	local number = tonumber(value) or 1
	if number == math.floor(number) then
		return tostring(math.floor(number))
	end
	return Trim(string.format("%.2f", number))
end

return BloodlineData