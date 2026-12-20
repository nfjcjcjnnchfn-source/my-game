local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig")) -- ⚠️ именно GameConfig

local NumberSuffix = {}

-- Карта строится ТОЧНО как в твоей игре: множитель = 1000^i, index 1 = "k"
local lookup = { [""] = 0 } -- без суффикса => 1000^0 = 1
for i, s in ipairs(GameConfig.Suffixes) do
	lookup[string.lower(s)] = i
end

function NumberSuffix.parse(text)
	local numStr, suf = string.match(tostring(text), "([%-%d%.]+)%s*(%a*)")
	if not numStr then return nil end
	local n = tonumber(numStr)
	if not n then return nil end
	local power = lookup[string.lower(suf or "")]
	if power == nil then
		warn("[NumberSuffix] Неизвестный суффикс: '" .. tostring(suf) .. "' в тексте '" .. tostring(text) .. "'")
		return nil
	end
	return n * (1000 ^ power)
end

-- PlayerData хранит сырые числа -> вернётся число как есть
function NumberSuffix.toNumber(value)
	if type(value) == "number" then return value end
	if type(value) == "string" then return NumberSuffix.parse(value) end
	return nil
end

return NumberSuffix