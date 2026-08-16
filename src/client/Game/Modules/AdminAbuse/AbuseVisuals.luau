local AbuseVisuals = {}
AbuseVisuals.Inited = false

function AbuseVisuals:Init()
	if AbuseVisuals.Inited then
		return
	end
	AbuseVisuals.Inited = true

	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local player = Players.LocalPlayer
	local adminAbuseEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("AdminAbuse")
	local startVisual = adminAbuseEvents:WaitForChild("StartVisual")
	local stopVisual = adminAbuseEvents:WaitForChild("StopVisual")

	local activeToken = 0

	local function cleanup()
		activeToken += 1
	end

	local function start(data)
		cleanup()
		activeToken += 1
		local token = activeToken
		local duration = math.max(1, math.floor(tonumber(data and data.duration) or 45))

		task.spawn(function()
			local startTime = os.clock()
			while activeToken == token and os.clock() - startTime < duration do
				task.wait(0.5)
			end
			if activeToken == token then
				cleanup()
			end
		end)
	end

	startVisual.OnClientEvent:Connect(start)
	stopVisual.OnClientEvent:Connect(cleanup)
end

return AbuseVisuals