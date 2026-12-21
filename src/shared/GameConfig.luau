local config = {}

config.Currencies = {
	"Cash", "Prestige", "MegaPrestige", "SuperPrestige", "UltraPrestige"
}

config.StartingValues = {
	Cash = 0,
	Prestige = 0,
	MegaPrestige = 0,
	SuperPrestige = 0,
	UltraPrestige = 0
}

config.ResetsOnAward = {
	MegaPrestige  = {"Cash", "Prestige"},
	SuperPrestige = {"Cash", "Prestige", "MegaPrestige"},
	UltraPrestige = {"Cash", "Prestige", "MegaPrestige", "SuperPrestige"}
}

config.Suffixes = {
	[1] = "k", [2] = "M", [3] = "B", [4] = "T", [5] = "Qa", [6] = "Qi", [7] = "Sx", [8] = "Sp", [9] = "Oc", [10] = "No",
	[11] = "Dc", [12] = "UDc", [13] = "DDc", [14] = "TDc", [15] = "QaDc", [16] = "QiDc", [17] = "SxDc", [18] = "SpDc", [19] = "OcDc", [20] = "NDc",
	[21] = "Vg", [22] = "UVg", [23] = "DVg", [24] = "TVg", [25] = "QaVg", [26] = "QiVg", [27] = "SxVg", [28] = "SpVg", [29] = "OcVg", [30] = "NVg",
	[31] = "Tg", [32] = "UTg", [33] = "DTg", [34] = "TTg", [35] = "QaTg", [36] = "QiTg", [37] = "SxTg", [38] = "SpTg", [39] = "OcTg", [40] = "NTg",
	[41] = "Qd", [42] = "UQd", [43] = "DQd", [44] = "TQd", [45] = "QaQd",
	
	[46] = "QiQd", [47] = "SxQd", [48] = "SpQd", [49] = "OcQd", [50] = "NQd",
	[51] = "Qq", [52] = "UQq", [53] = "DQq", [54] = "TQq", [55] = "QaQq", [56] = "QiQq", [57] = "SxQq", [58] = "SpQq", [59] = "OcQq", [60] = "NQq",
	[61] = "Sg", [62] = "USg", [63] = "DSg", [64] = "TSg", [65] = "QaSg", [66] = "QiSg", [67] = "SxSg", [68] = "SpSg", [69] = "OcSg", [70] = "NSg",
	[71] = "St", [72] = "USt", [73] = "DSt", [74] = "TSt", [75] = "QaSt", [76] = "QiSt", [77] = "SxSt", [78] = "SpSt", [79] = "OcSt", [80] = "NSt",
	[81] = "Og", [82] = "UOg", [83] = "DOg", [84] = "TOg", [85] = "QaOg", [86] = "QiOg", [87] = "SxOg", [88] = "SpOg", [89] = "OcOg", [90] = "NOg",
	[91] = "Nn", [92] = "UNn", [93] = "DNn", [94] = "TNn", [95] = "QaNn", [96] = "QiNn", [97] = "SxNn", [98] = "SpNn", [99] = "OcNn", [100] = "NNn"
}

config.SuffixMap = {}
config.SuffixValues = {}
for i, s in ipairs(config.Suffixes) do
	local value = 1000 ^ i
	config.SuffixMap[string.lower(s)] = value
	config.SuffixValues[i] = value
end
local decimal = require(script.Parent:WaitForChild("AscensionDecimal"))
decimal.setup(config.Suffixes)
function config.ParseShorthand(value)
	local raw = decimal.parse(value)
	return raw and decimal.number(raw) or 0
end
config.FormatNumber = decimal.format
return config