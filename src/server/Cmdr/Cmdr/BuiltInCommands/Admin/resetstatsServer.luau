local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")

local DataManager = require(Services:WaitForChild("DataManager"))
local DefaultStats = require(Services:WaitForChild("DataManager"):WaitForChild("Template"))

return function(context, reciver: Player)
	if not reciver or reciver == "" then
		return "Error: reciver cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end

	local plr_reciver = reciver[1]
	DataManager:UpdatePlayerData(plr_reciver, function(dt)
		for Key, val in DefaultStats do
			dt[Key] = DefaultStats[Key]
		end
	end)
	
	plr_reciver:Kick("your data has been reset")

	return string.format("success reseted data for %s", plr_reciver.Name)
end