local ServerScriptService = game:GetService("ServerScriptService")
local ServerSettings = require(ServerScriptService:WaitForChild("ServerConfiguration"))

return function(plr: Player, leaderstats_data)
	if not plr then
		return
	end

	local source = leaderstats_data or {}

	local existing = plr:FindFirstChild("leaderstats")
	if existing then
		existing:Destroy()
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	for _, statName in ipairs(ServerSettings.leaderstats_orders) do
		local value = source[statName]
		if value == nil then
			value = 0
		end

		local stat
		if type(value) == "number" then
			stat = Instance.new("NumberValue")
		else
			stat = Instance.new("StringValue")
			value = tostring(value)
		end

		stat.Name = statName
		stat.Value = value
		stat.Parent = leaderstats
	end

	leaderstats.Parent = plr

	return leaderstats
end