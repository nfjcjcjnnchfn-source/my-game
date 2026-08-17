local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerSettings = require(ServerScriptService:WaitForChild("ServerConfiguration"))
local BigNumbers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Public"):WaitForChild("BigNumbers"))

local NUMBER_LIMIT = 1e15

local STAT_KINDS = {
	["Muscle"] = "big",
	["Kill Streak"] = "number",
	["Fame"] = "text",
	["Stage"] = "number",
}

local function SafeNumber(value: any): number
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge or number < 0 then
		return 0
	end
	return number
end

local function ResolveKind(statName: string, value: any): string
	local kind = STAT_KINDS[statName]
	if kind then
		return kind
	end
	if type(value) == "number" then
		return "number"
	end
	return "text"
end

local function ResolveDisplay(kind: string, value: any): (string, any)
	if kind == "big" then
		return "StringValue", BigNumbers.Format(SafeNumber(value))
	end

	if kind == "number" then
		local number = math.floor(SafeNumber(value))
		if number > NUMBER_LIMIT then
			number = NUMBER_LIMIT
		end
		return "NumberValue", number
	end

	if value == nil then
		return "StringValue", ""
	end

	return "StringValue", tostring(value)
end

local function EnsureFolder(plr: Player): Folder
	local existing = plr:FindFirstChild("leaderstats")
	if existing then
		if existing:IsA("Folder") then
			return existing
		end
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = plr

	return folder
end

local function EnsureStat(folder: Folder, statName: string, className: string, value: any)
	local stat = folder:FindFirstChild(statName)

	if stat and not stat:IsA(className) then
		stat:Destroy()
		stat = nil
	end

	if not stat then
		stat = Instance.new(className)
		stat.Name = statName
		stat.Value = value
		stat.Parent = folder
		return stat
	end

	if stat.Value ~= value then
		stat.Value = value
	end

	return stat
end

return function(plr: Player, leaderstats_data)
	if not plr or not plr.Parent then
		return nil
	end

	local source = leaderstats_data or {}
	local folder = EnsureFolder(plr)

	for _, statName in ipairs(ServerSettings.leaderstats_orders) do
		local raw = source[statName]
		local kind = ResolveKind(statName, raw)
		local className, value = ResolveDisplay(kind, raw)
		EnsureStat(folder, statName, className, value)
	end

	return folder
end