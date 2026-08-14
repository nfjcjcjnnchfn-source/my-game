local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Services = ServerScriptService:WaitForChild("Services")

local DataManager = require(Services:WaitForChild("DataManager"))

return function(context, reciver: Player, gamepass: string, enabled: boolean)
	if not reciver or reciver == "" then
		return "Error: reciver cannot be empty."
	end

	if not gamepass or gamepass == "" then
		return "Error: gamepass cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end

	local plr_reciver = reciver[1]
	DataManager:UpdatePlayerData(plr_reciver, function(dt)
		dt.Gamepasses[gamepass] = enabled
	end)

	return string.format("Gamepass seted for %s. now gamepass is - %s.", plr_reciver.Name, (enabled == true and "enabled" or "disabled"))
end