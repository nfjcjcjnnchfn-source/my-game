local decimal = {}
local precision = 6
local places = {}
local names = {}
local function trim(s)
	local first = s:find("[^0]")
	return first and s:sub(first) or "0"
end
function decimal.setup(suffixes)
	for index, name in ipairs(suffixes) do
		places[name:lower()] = 3*index
		names[index] = name
	end
end
function decimal.valid(s)
	return type(s) == "string" and #s > 0 and #s <= 307 and (s == "0" or s:match("^[1-9]%d*$") ~= nil)
end
function decimal.parse(v)
	if type(v) == "number" then
		if not (v >= 0 and v < 1e301) then return nil end
		v = string.format("%.17g",v)
	end
	if type(v) ~= "string" or #v > 350 then return nil end
	local text = v:lower():match("^%s*(.-)%s*$")
	local base,exp = text:match("^([%d.]+)e([+-]?%d+)$")
	local power
	if base then
		power = tonumber(exp)
	else
		local suffix
		base,suffix = text:match("^([%d.]+)%s*(%a*)$")
		power = suffix == "" and 0 or places[suffix]
	end
	if not power or math.abs(power) > 324 then return nil end
	local a,b = base:match("^(%d+)%.?(%d*)$")
	if not a then return nil end
	local raw = a..b
	local shift = precision+power-#b
	if shift < 0 then
		local last = #raw+shift
		local rounding = last >= 0 and raw:sub(last+1,last+1) >= "5"
		raw = last > 0 and raw:sub(1,last) or "0"
		if rounding then raw = decimal.add(trim(raw),"1") end
	else
		raw = raw..string.rep("0",shift)
	end
	if not raw then return nil end
	raw = trim(raw)
	if decimal.valid(raw) then return raw end
end
function decimal.compare(a,b)
	if a == b then return 0 end
	if #a ~= #b then return #a < #b and -1 or 1 end
	return a < b and -1 or 1
end
local function combine(a,b,sign)
	local i,j,carry = #a,#b,0
	local chunks = {}
	local index = math.ceil(math.max(i,j)/6)
	while index > 0 do
		local x = i > 0 and tonumber(a:sub(math.max(1,i-5),i)) or 0
		local y = j > 0 and tonumber(b:sub(math.max(1,j-5),j)) or 0
		local n = x+sign*y+carry
		carry = math.floor(n/1000000)
		chunks[index] = string.format("%06d",n-carry*1000000)
		i,j,index = i-6,j-6,index-1
	end
	if carry < 0 then return nil end
	local result = trim((carry == 1 and "1" or "")..table.concat(chunks))
	if #result <= 307 then return result end
end
function decimal.add(a,b)
	if a == "0" then return b end
	if b == "0" then return a end
	return combine(a,b,1)
end
function decimal.sub(a,b)
	if a == b then return "0" end
	return combine(a,b,-1)
end
function decimal.scale(a,factor,shift)
	if a == "0" or factor == 0 then return "0" end
	if factor < 0 or factor > 30000000 or factor%1 ~= 0 then return nil end
	local carry = 0
	local parts = {}
	for i = #a,1,-6 do
		local n = tonumber(a:sub(math.max(1,i-5),i))*factor+carry
		carry = math.floor(n/1000000)
		parts[math.ceil(i/6)] = string.format("%06d",n%1000000)
	end
	local raw = trim(tostring(carry)..table.concat(parts))
	if shift < 0 then
		raw = #raw > -shift and raw:sub(1,#raw+shift) or "0"
	elseif raw ~= "0" then
		raw = raw..string.rep("0",shift)
	end
	if #raw <= 307 then return raw end
end
function decimal.number(s)
	return tonumber(s.."e-6")
end
function decimal.format(n)
	if type(n) ~= "number" or not (n >= 0 and n < math.huge) then return "?" end
	if n == 0 then return "0" end
	if n < 0.001 then return "<0.001" end
	local index = math.max(0,math.min(#names,math.floor(math.log10(n)/3)))
	local scaled = n/(1000^index)
	if scaled >= 999.995 and index < #names then scaled,index = scaled/1000,index+1 end
	local text = string.format(scaled < 1 and "%.3f" or "%.2f",scaled)
	return (text:gsub("0+$",""):gsub("%.$","")) .. (names[index] or "")
end
return decimal