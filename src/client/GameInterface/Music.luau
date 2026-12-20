local music = {}
local paused = false
local current
local volumes = setmetatable({}, {__mode = "k"})
function music.pause()
	paused = true
	if current and current.IsPlaying then current:Pause() end
end
function music.resume()
	paused = false
	if current and current.IsPaused then current:Resume() end
end
function music.start()
	local folder = workspace:WaitForChild("Sounds")
	local last
	local function prepare(sound)
		if sound:IsA("Sound") and not volumes[sound] then
			volumes[sound] = sound.Volume > 0 and sound.Volume or 1
			sound.Looped = false
			sound:Stop()
		end
	end
	folder.ChildAdded:Connect(prepare)
	for _, sound in ipairs(folder:GetChildren()) do prepare(sound) end
	while folder.Parent do
		local choices = {}
		for _, sound in ipairs(folder:GetChildren()) do
			if volumes[sound] and sound ~= last then table.insert(choices, sound) end
		end
		if paused then
			task.wait(0.25)
		elseif #choices == 0 then
			last = nil
			task.wait(1)
		else
			local sound = choices[math.random(#choices)]
			last = sound
			current = sound
			sound.Volume = 0
			sound:Play()
			local deadline = os.clock() + 12
			repeat
				task.wait(0.1)
				if sound.IsLoaded then
					local fade = math.clamp(math.min(sound.TimePosition, sound.TimeLength - sound.TimePosition)/2, 0, 1)
					sound.Volume = volumes[sound] * fade
				end
			until sound.Parent ~= folder or not paused and (sound.IsLoaded and not sound.IsPlaying or not sound.IsLoaded and os.clock() >= deadline)
			sound:Stop()
			current = nil
		end
	end
end
return music
