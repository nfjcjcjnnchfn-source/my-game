local config = require(script.Parent:WaitForChild("GameConfig"))
local decimal = require(script.Parent:WaitForChild("AscensionDecimal"))
local function parse(value)
	local raw = decimal.parse(value)
	return raw and decimal.number(raw) or nil
end
return {parse=parse,toNumber=parse}