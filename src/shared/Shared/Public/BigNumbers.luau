local BigNumbers = {}

BigNumbers.Suffixes = {
	{ "K", 1e3 },
	{ "M", 1e6 },
	{ "B", 1e9 },
	{ "T", 1e12 },
	{ "Qa", 1e15 },
	{ "Qi", 1e18 },
	{ "Sx", 1e21 },
	{ "Sp", 1e24 },
	{ "Oc", 1e27 },
	{ "No", 1e30 },
	{ "Dc", 1e33 },
	{ "Ud", 1e36 },
	{ "Dd", 1e39 },
	{ "Td", 1e42 },
	{ "Qad", 1e45 },
	{ "Qid", 1e48 },
	{ "Sxd", 1e51 },
	{ "Spd", 1e54 },
	{ "Od", 1e57 },
	{ "Nd", 1e60 },
	{ "Vg", 1e63 },
	{ "Uvg", 1e66 },
	{ "Dvg", 1e69 },
	{ "Tvg", 1e72 },
	{ "Qavg", 1e75 },
}

local LOOKUP = {}

for _, entry in BigNumbers.Suffixes do
	LOOKUP[entry[1]:lower()] = entry[2]
end

function BigNumbers.Parse(input: any): number?
	if type(input) == "number" then
		if input ~= input or input == math.huge or input <= 0 then
			return nil
		end
		return input
	end

	if type(input) ~= "string" then
		return nil
	end

	local clean = input:gsub("[%s,_]", "")
	if clean == "" then
		return nil
	end

	local digits, suffix = clean:match("^([%d%.]+)(%a*)$")
	if not digits then
		return nil
	end

	local value = tonumber(digits)
	if not value or value ~= value then
		return nil
	end

	if suffix ~= "" then
		local scale = LOOKUP[suffix:lower()]
		if not scale then
			return nil
		end
		value *= scale
	end

	if value <= 0 or value == math.huge then
		return nil
	end

	return value
end

function BigNumbers.Format(value: any): string
	local number = tonumber(value) or 0
	if number <= 0 then
		return "0"
	end

	for index = #BigNumbers.Suffixes, 1, -1 do
		local entry = BigNumbers.Suffixes[index]
		if number >= entry[2] then
			local scaled = math.floor((number / entry[2]) * 100) / 100
			local text = string.format("%.2f", scaled)
			text = text:gsub("0+$", "")
			text = text:gsub("%.$", "")
			return text .. entry[1]
		end
	end

	return tostring(math.floor(number))
end

return BigNumbers