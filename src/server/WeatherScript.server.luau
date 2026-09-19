local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local skiesFolder = ServerStorage:WaitForChild("Skies")

local sunnySky = Lighting:WaitForChild("SunnySky")
local sunSky = skiesFolder:WaitForChild("SunSky")
local rainSky = skiesFolder:WaitForChild("RainSky")

local currentWeather = "Sunny"
local isRaining = false


local rainStartSound = Instance.new("Sound")
rainStartSound.SoundId = "rbxassetid://140089926923698"
rainStartSound.Parent = SoundService

local rainLoopSound = Instance.new("Sound")
rainLoopSound.SoundId = "rbxassetid://138911277964858"
rainLoopSound.Looped = true
rainLoopSound.Volume = 0.5
rainLoopSound.Parent = SoundService


local function changeSky(newSky)
	for _, obj in pairs(Lighting:GetChildren()) do
		if obj:IsA("Sky") then
			obj:Destroy()
		end
	end

	local clone = newSky:Clone()
	clone.Parent = Lighting
end


local function updateSkyByTime()
	if isRaining then return end

	local time = Lighting.ClockTime

	if time >= 10 and time < 18 then
		changeSky(sunSky)
	else
		changeSky(sunnySky)
	end
end


local function tweenLighting(isRain)
	local goal = {}

	if isRain then
		goal.Brightness = 1
		goal.FogEnd = 150
	else
		goal.Brightness = 2
		goal.FogEnd = 1000
	end

	TweenService:Create(Lighting, TweenInfo.new(5), goal):Play()
end


local function startRain()
	isRaining = true
	currentWeather = "Rain"

	tweenLighting(true)
	changeSky(rainSky)

	rainStartSound:Play()
	rainStartSound.Ended:Wait()

	rainLoopSound:Play()
end


local function stopRain()
	isRaining = false
	currentWeather = "Sunny"

	rainLoopSound:Stop()

	tweenLighting(false)
	updateSkyByTime()
end


task.spawn(function()
	while true do
		task.wait(600)

		if not isRaining then
			if math.random(1, 2) == 1 then
				startRain()
			end
		else
			stopRain()
		end
	end
end)


task.spawn(function()
	while true do
		task.wait(5)
		updateSkyByTime()
	end
end)