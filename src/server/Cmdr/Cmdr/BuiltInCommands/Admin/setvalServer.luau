local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")

local DataManager = require(Services:WaitForChild("DataManager"))
local DefaultStats = require(Services:WaitForChild("DataManager"):WaitForChild("Template"))

return function(context, reciver: Player, parent, key, value)
	if not reciver or reciver == "" then
		return "Error: reciver cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end
	
	if not parent or parent == "" then
		return "Error: parent cannot be empty."
	end
	
	if not key or key == "" then
		return "Error: key cannot be empty."
	end
	
	if not value or value == "" then
		return "Error: value cannot be empty."
	end

	local plr_reciver = reciver[1]
	DataManager:UpdatePlayerData(plr_reciver, function(dt)
		local parent_type = type(dt[parent])
		local currentkey_type
		if parent_type then
			currentkey_type = type(dt[parent][key])
		end
		if parent_type == "table" then
			if currentkey_type == "number" then
				dt[parent][key] = tonumber(value)
			elseif currentkey_type == "string" then
				dt[parent][key] = tostring(value)
			elseif currentkey_type == "boolean" then
				dt[parent][key] = value == "true"
			else
				return "Error: Invalid value type."
			end
		else
			if parent_type == "number" then
				dt[parent] = tonumber(value)
			elseif parent_type == "string" then
				dt[parent] = tostring(value)
			elseif parent_type == "boolean" then
				dt[parent] = value == "true"
			else
				return "Error: Invalid value type."
			end
		end
	end)

	return string.format("success gived stats for %s", plr_reciver.Name)
end