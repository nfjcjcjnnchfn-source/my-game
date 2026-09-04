local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local NightToggle = script:GetAttribute("NightToggle")
local MinWait = script:GetAttribute("MinWait")
local MaxWait = script:GetAttribute("MaxWait")
local FireworkModule = require(script:WaitForChild("Fireworks"))

-- Initialize NightTime based on current ClockTime at startup
local NightTime = (game.Lighting.ClockTime >= 23 or game.Lighting.ClockTime <= 3)

local fireworksFolder = workspace:WaitForChild("Fireworks", 10)
if not fireworksFolder then
	warn("[Fireworks] 'Fireworks' folder not found in workspace!")
	return
end

for _, fireworks in pairs(fireworksFolder:GetChildren()) do
	if fireworks.Name == "FireworkLauncher" then
		-- Make launcher persistent so Start/Finish parts replicate to all clients with StreamingEnabled
		fireworks.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

		task.spawn(function()
			if NightToggle == true then
				while true do
					task.wait(math.random(MinWait, MaxWait * 5))
					if NightTime then
						local ok, err = pcall(FireworkModule.CreateFireworkParams, FireworkModule, fireworks)
						if not ok then
							warn("[Fireworks] Error firing:", err)
						end
					end
				end
			else
				while true do
					task.wait(math.random(MinWait, MaxWait * 5))
					local ok, err = pcall(FireworkModule.CreateFireworkParams, FireworkModule, fireworks)
					if not ok then
						warn("[Fireworks] Error firing:", err)
					end
				end
			end
		end)
		
		for _, parts in pairs(fireworks:GetChildren()) do
			if parts.Name == "Start" or parts.Name == "Finish" then
				parts.Transparency = 1
			end
		end
	end
end
game.Players.PlayerAdded:Connect(function(plr)
	if game.Lighting.ClockTime >= 23 or game.Lighting.ClockTime <= 3 then
		NightTime = true
	else
		NightTime = false
	end
end)
game.Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	if game.Lighting.ClockTime >= 23 or game.Lighting.ClockTime <= 3 then
		NightTime = true
	else
		NightTime = false
	end
end)
