local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ToggleRadioPlay = ReplicatedStorage:WaitForChild("ToggleRadioPlay")

local Workspace = game:GetService("Workspace")
local radio = Workspace:FindFirstChild("Radio")

-- Store the last paused position
local lastPausedPosition = 0

local function toggleRadioPlaying()
	if radio then
		local playSound = radio:FindFirstChild("Play")
		if playSound and playSound:IsA("Sound") then
			if playSound.Playing then
				-- Pause will keep the current TimePosition
				playSound:Pause()
				lastPausedPosition = playSound.TimePosition
			else
				-- If the sound was stopped or reset, restore the last paused position
				if math.abs(playSound.TimePosition - lastPausedPosition) > 0.05 then
					playSound.TimePosition = lastPausedPosition
				end
				playSound:Play()
			end
		end
	end
end

ToggleRadioPlay.OnServerEvent:Connect(function(player)
	toggleRadioPlaying()
end)

