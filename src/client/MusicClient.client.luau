local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local musicBridge = require(ReplicatedStorage:WaitForChild("UIModules"):WaitForChild("musicBridge"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local musicUpdate = remotes:WaitForChild("MusicUpdate")
local musicState = remotes:WaitForChild("MusicState")

local targetVolume = 1
local muteFadeTime = 0.5

local sound = Instance.new("Sound")
sound.Name = "MusicPlayer"
sound.Volume = 0
sound.Parent = SoundService

local activeToken = 0
local activeTween = nil
local lastStartTime = nil
local muted = false

local function currentTarget()
	return muted and 0 or targetVolume
end

local function stopTween()
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
end

local function tweenVolume(target, duration)
	stopTween()
	if duration <= 0 then
		sound.Volume = target
		return
	end
	activeTween = TweenService:Create(
		sound,
		TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ Volume = target }
	)
	activeTween:Play()
end

local function applyTrack(info)
	if not info or info.startTime == lastStartTime then
		return
	end
	lastStartTime = info.startTime

	activeToken += 1
	local token = activeToken

	local elapsed = workspace:GetServerTimeNow() - info.startTime
	if elapsed < 0 then
		elapsed = 0
	end
	if elapsed >= info.length then
		return
	end

	stopTween()
	sound.SoundId = info.soundId
	sound.TimePosition = elapsed
	sound:Play()

	local goal = currentTarget()
	local untilFadeOut = info.length - info.fadeOut - elapsed

	if elapsed < info.fadeIn then
		sound.Volume = goal * (elapsed / info.fadeIn)
		tweenVolume(goal, info.fadeIn - elapsed)
	elseif untilFadeOut > 0 then
		sound.Volume = goal
	end

	if untilFadeOut > 0 then
		task.delay(untilFadeOut, function()
			if token ~= activeToken then
				return
			end
			tweenVolume(0, info.fadeOut)
		end)
	else
		local remaining = info.length - elapsed
		if remaining > 0 then
			sound.Volume = goal * math.clamp(remaining / info.fadeOut, 0, 1)
			tweenVolume(0, remaining)
		end
	end
end

musicBridge.register(function(value)
	if muted == value then
		return
	end
	muted = value
	tweenVolume(currentTarget(), muteFadeTime)
end)

musicUpdate.OnClientEvent:Connect(applyTrack)

task.spawn(function()
	local ok, info = pcall(function()
		return musicState:InvokeServer()
	end)
	if ok then
		applyTrack(info)
	end
end)