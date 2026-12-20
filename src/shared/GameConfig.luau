local Config = {}

Config.Currencies = {
	"Cash", "Prestige", "MegaPrestige", "SuperPrestige", "UltraPrestige"
}

Config.StartingValues = {
	Cash = 0,
	Prestige = 0,
	MegaPrestige = 0,
	SuperPrestige = 0,
	UltraPrestige = 0
}

Config.ResetsOnAward = {
	MegaPrestige  = {"Cash", "Prestige"},
	SuperPrestige = {"Cash", "Prestige", "MegaPrestige"},
	UltraPrestige = {"Cash", "Prestige", "MegaPrestige", "SuperPrestige"}
}

-- Множители усилены по ЦЕЛЕВОЙ валюте: Cash x5, Prestige x5, MegaPrestige x5, SuperPrestige x3
Config.Boosts = {
	Prestige = {
		Cash = {Base = 1, PerLevel = 0.125}          -- 0.025 * 5
	},
	MegaPrestige = {
		Prestige = {Base = 1, PerLevel = 1.20},      -- 0.24 * 5
		Cash     = {Base = 1, PerLevel = 0.50}       -- 0.10 * 5
	},
	SuperPrestige = {
		MegaPrestige = {Base = 1, PerLevel = 2.50},  -- 0.50 * 5
		Prestige     = {Base = 1, PerLevel = 1.20},  -- 0.24 * 5
		Cash         = {Base = 1, PerLevel = 0.50}   -- 0.10 * 5
	},
	UltraPrestige = {
		SuperPrestige = {Base = 1, PerLevel = 3.0},  -- 1.0 * 3
		MegaPrestige  = {Base = 1, PerLevel = 2.50}, -- 0.50 * 5
		Prestige      = {Base = 1, PerLevel = 1.20}, -- 0.24 * 5
		Cash          = {Base = 1, PerLevel = 0.50}  -- 0.10 * 5
	}
}

Config.Suffixes = {
	[1] = "k", [2] = "M", [3] = "B", [4] = "T", [5] = "Qa", [6] = "Qi", [7] = "Sx", [8] = "Sp", [9] = "Oc", [10] = "No",
	[11] = "Dc", [12] = "UDc", [13] = "DDc", [14] = "TDc", [15] = "QaDc", [16] = "QiDc", [17] = "SxDc", [18] = "SpDc", [19] = "OcDc", [20] = "NDc",
	[21] = "Vg", [22] = "UVg", [23] = "DVg", [24] = "TVg", [25] = "QaVg", [26] = "QiVg", [27] = "SxVg", [28] = "SpVg", [29] = "OcVg", [30] = "NVg",
	[31] = "Tg", [32] = "UTg", [33] = "DTg", [34] = "TTg", [35] = "QaTg", [36] = "QiTg", [37] = "SxTg", [38] = "SpTg", [39] = "OcTg", [40] = "NTg",
	[41] = "Qd", [42] = "UQd", [43] = "DQd", [44] = "TQd", [45] = "QaQd",
	-- +55 новых
	[46] = "QiQd", [47] = "SxQd", [48] = "SpQd", [49] = "OcQd", [50] = "NQd",
	[51] = "Qq", [52] = "UQq", [53] = "DQq", [54] = "TQq", [55] = "QaQq", [56] = "QiQq", [57] = "SxQq", [58] = "SpQq", [59] = "OcQq", [60] = "NQq",
	[61] = "Sg", [62] = "USg", [63] = "DSg", [64] = "TSg", [65] = "QaSg", [66] = "QiSg", [67] = "SxSg", [68] = "SpSg", [69] = "OcSg", [70] = "NSg",
	[71] = "St", [72] = "USt", [73] = "DSt", [74] = "TSt", [75] = "QaSt", [76] = "QiSt", [77] = "SxSt", [78] = "SpSt", [79] = "OcSt", [80] = "NSt",
	[81] = "Og", [82] = "UOg", [83] = "DOg", [84] = "TOg", [85] = "QaOg", [86] = "QiOg", [87] = "SxOg", [88] = "SpOg", [89] = "OcOg", [90] = "NOg",
	[91] = "Nn", [92] = "UNn", [93] = "DNn", [94] = "TNn", [95] = "QaNn", [96] = "QiNn", [97] = "SxNn", [98] = "SpNn", [99] = "OcNn", [100] = "NNn"
}

-- Предпосчёт: суффикс -> множитель и индекс -> множитель (быстрее в рантайме)
Config.SuffixMap = {}
Config.SuffixValues = {}
for i, s in ipairs(Config.Suffixes) do
	local value = 1000 ^ i
	Config.SuffixMap[string.lower(s)] = value
	Config.SuffixValues[i] = value
end

function Config.GetMultiplier(currency, playerData)
	local totalMult = 1
	for boostCurrency, targets in pairs(Config.Boosts) do
		local conf = targets[currency]
		if conf then
			local amount = playerData[boostCurrency] or 0
			totalMult = totalMult * (conf.Base + (amount * conf.PerLevel))
		end
	end
	return totalMult
end

function Config.ParseShorthand(val)
	if typeof(val) == "number" then return val end
	if typeof(val) ~= "string" then return 0 end
	val = string.gsub(val, "[%s,]", "")
	val = string.lower(val)
	local numStr, suffixStr = string.match(val, "^(%d+%.?%d*)(%a*)$")
	if not numStr then return 0 end
	local num = tonumber(numStr)
	if not num then return 0 end
	if suffixStr == "" then return num end
	local mult = Config.SuffixMap[suffixStr]
	if mult then return num * mult end
	return 0
end

function Config.FormatNumber(n)
	if n < 1000 then
		if math.abs(n % 1) < 0.001 then
			return string.format("%.0f", n)
		else
			return string.format("%.2f", n)
		end
	end

	local suffixIndex = math.floor(math.log10(n) / 3)
	if suffixIndex < 1 then suffixIndex = 1 end
	if suffixIndex > #Config.Suffixes then suffixIndex = #Config.Suffixes end

	local scaled = n / Config.SuffixValues[suffixIndex]

	local formatted = string.format("%.2f", scaled)
	if string.sub(formatted, -3) == ".00" then
		formatted = string.sub(formatted, 1, -4)
	elseif string.sub(formatted, -1) == "0" then
		formatted = string.sub(formatted, 1, -2)
	end

	return formatted .. Config.Suffixes[suffixIndex]
end

return Config