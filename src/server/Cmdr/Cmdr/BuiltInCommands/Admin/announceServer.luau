local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remoteEvent = ReplicatedStorage:WaitForChild("AnnouncementEvent")

return function(context, text, color)
	if not text or text == "" then
		return "Error: Text cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end

	local players = Players:GetPlayers()
	if #players == 0 then
		return "No players to send message to."
	end

	remoteEvent:FireAllClients(text, executor.Name, executor.UserId, color)

	return "Announcement sent to " .. #players .. " players."
end