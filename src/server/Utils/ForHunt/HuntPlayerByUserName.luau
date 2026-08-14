local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = Shared:WaitForChild("Utils")

local TeleportAsync = require("../TeleportService/TeleportAsync")

return function (Player: Player,Username: string)
	local UserId = nil
	local success, result = pcall(function()
		UserId = Players:GetUserIdFromNameAsync(Username)
	end)
	if not success then
		local indx = 0
		repeat
			task.wait(.5)
			indx += 1
			success, result = pcall(function()
				UserId = Players:GetUserIdFromNameAsync(Username)
			end)
		until success or indx >= 5
	end
	if not UserId then
		return false, string.format("@%s is not a valid username.", Username)
	end
	local TeleportingTo = Players:GetPlayerByUserId(UserId)
	local succes, result = pcall(function()
		TeleportingTo = Players:GetPlayerByUserId(UserId)
	end)
	if TeleportingTo then
		return false, string.format("Player %s already in your server.", Username)
	end
	local tp_result, err = TeleportAsync(Player, UserId)
	return tp_result, err
end