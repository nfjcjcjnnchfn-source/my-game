local ServerScriptService = game:GetService("ServerScriptService")
local ServerSettings = require(ServerScriptService:WaitForChild("ServerConfiguration"))

return function(plr: Player, leaderstats_data)
	local existing = plr:FindFirstChild("leaderstats")
	if existing then
		existing:Destroy()
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = plr

	for _, statName in ipairs(ServerSettings.leaderstats_orders) do
		local value = leaderstats_data[statName] or 0

		if type(value) ~= "number" then
			local stat = Instance.new("StringValue")
			stat.Name = statName
			stat.Value = value
			stat.Parent = leaderstats
		else
			local stat = Instance.new("NumberValue")
			stat.Name = statName
			stat.Value = value
			stat.Parent = leaderstats
		end
	end
end