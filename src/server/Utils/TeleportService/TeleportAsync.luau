local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

return function (Player: Player, TargetUserId: number)
	if not Player or not TargetUserId then
		return false, "Invalid arguments"
	end

	if Player.UserId == TargetUserId then
		return false, "Cannot teleport to yourself"
	end

	local TargetInstance = nil
	local attempts = 0
	local maxAttempts = 10

	while attempts < maxAttempts do
		attempts = attempts + 1
		local success, result = pcall(function()
			return TeleportService:GetPlayerPlaceInstanceAsync(TargetUserId)
		end)

		if success and result then
			TargetInstance = result
			break
		end

		if attempts < maxAttempts then
			task.wait(0.5 + (attempts * 0.1))
		end
	end

	if not TargetInstance then
		return false, "Player not found in game or not connected"
	end

	local TeleportOptions = Instance.new("TeleportOptions")
	TeleportOptions.ServerInstanceId = TargetInstance.ServerInstanceId
	TeleportOptions.ReservedServerAccessCode = TargetInstance.ReservedServerAccessCode

	local teleportSuccess = false
	local errorMessage = ""
	local retries = 3

	for i = 1, retries do
		local success, result = pcall(function()
			return TeleportService:TeleportAsync(TargetInstance.PlaceId, {Player}, TeleportOptions)
		end)

		if success then
			teleportSuccess = true
			break
		else
			errorMessage = tostring(result)
			if i < retries then
				task.wait(1 + (i * 0.5))
			end
		end
	end

	if not teleportSuccess then
		return false, errorMessage or "Failed to teleport"
	else
		return true, "Teleported successfully"
	end
end