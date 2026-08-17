local ServerScriptService = game:GetService("ServerScriptService")
local ServerSettings = require(ServerScriptService:WaitForChild("ServerConfiguration"))

local function EnsureFolder(plr: Player): Folder
	local existing = plr:FindFirstChild("leaderstats")
	if existing and existing:IsA("Folder") then
		return existing
	end

	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = plr

	return folder
end

local function EnsureStat(folder: Folder, statName: string, value: any)
	local isNumber = type(value) == "number"

	if isNumber then
		if value ~= value or value == math.huge or value == -math.huge then
			value = 0
		end
	else
		value = tostring(value)
	end

	local className = isNumber and "NumberValue" or "StringValue"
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
		local value = source[statName]
		if value == nil then
			value = 0
		end
		EnsureStat(folder, statName, value)
	end

	return folder
end