local config = require(script.Parent:WaitForChild("GameConfig"))
local logic = {}

local function parse(text)
	local raw = text:gsub("<.->", ""):gsub(",", "")
	local prefix, digits, tail = raw:match("^(.-)(%d+%.?%d*)(.*)$")
	if not digits or prefix:match("%-$") or tail:match("[%d%.]") then return end
	for i = #config.Currencies, 1, -1 do
		local currency = config.Currencies[i]
		local spaced = currency:gsub("Prestige", " Prestige")
		tail = tail:gsub(currency, ""):gsub(spaced, "")
	end
	local suffix = tail:match("^%s*(%a+)")
	if suffix and table.find(config.Currencies, suffix) then suffix = nil end
	local scale = suffix and config.SuffixMap[suffix:lower()] or nil
	if suffix and not scale then return end
	local value = tonumber(digits) * (scale or 1)
	if value >= 0 and value < math.huge then return value end
end

function logic.meets(player, preview, folder)
	local stats = player:FindFirstChild(folder)
	if not stats or not preview then return false end
	local found = false
	for _, label in ipairs(preview:GetDescendants()) do
		if label:IsA("TextLabel") and table.find(config.Currencies, label.Name) then
			local stat = stats:FindFirstChild(label.Name)
			local amount = parse(label.Text)
			if not amount or not stat or not (stat.Value >= amount) then return false end
			found = found or amount > 0
		end
	end
	return found
end
return logic
