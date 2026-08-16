local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local me = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Events = ReplicatedStorage:WaitForChild("Events")
local SettingsFolder = Events:WaitForChild("Settings")
local MusicEvent = SettingsFolder:WaitForChild("MUSIC")
local LocalData = require(Client:WaitForChild("LocalData"))

local BASE_VOLUME = 0.45
local DEATH_VOLUME = 1
local BASE_SPEED = 1
local DEATH_SPEED = 0.5
local FADE = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local WATCH_STEP = 0.75

local Music = {}

local track
local fade
local booted = false
local enabled = true
local phase = "alive"
local charToken = 0
local charBonds = {}
local watchAccum = 0
local watchConn
local settingConn

local function resolve()
	if track and track.Parent then
		return track
	end
	local box = SoundService:FindFirstChild("LocalSoundStorage") or SoundService:WaitForChild("LocalSoundStorage", 10)
	track = box and (box:FindFirstChild("Music_Sound") or box:WaitForChild("Music_Sound", 10))
	if track then
		track.Looped = true
	end
	return track
end

local function targets()
	if phase == "dead" then
		return DEATH_VOLUME, DEATH_SPEED
	end
	return BASE_VOLUME, BASE_SPEED
end

local function play()
	local sound = resolve()
	if not sound or not enabled then
		return
	end
	sound.Looped = true
	if not sound.IsPlaying then
		if not pcall(function() sound:Resume() end) or not sound.IsPlaying then
			pcall(function() sound:Play() end)
		end
	end
end

local function retune(snap)
	local sound = resolve()
	if not sound then
		return
	end
	if fade then
		fade:Cancel()
		fade = nil
	end
	local vol, speed = targets()
	if not enabled then
		vol = 0
	end
	if snap then
		sound.Volume = vol
		sound.PlaybackSpeed = speed
		return
	end
	fade = TweenService:Create(sound, FADE, { Volume = vol, PlaybackSpeed = speed })
	fade:Play()
end

local function shift(next)
	if phase == next then
		return
	end
	phase = next
	retune(false)
end

local function startWatch()
	if watchConn then
		return
	end
	watchConn = RunService.Heartbeat:Connect(function(dt)
		watchAccum += dt
		if watchAccum < WATCH_STEP then
			return
		end
		watchAccum = 0
		if not enabled then
			return
		end
		local sound = resolve()
		if sound and not sound.IsPlaying then
			play()
		end
	end)
end

local function readSetting()
	if not LocalData.IsLoaded then
		local budget = 10
		while not LocalData.IsLoaded and budget > 0 do
			budget -= task.wait(0.1)
		end
	end
	local data = LocalData.Data
	if data and data.Settings and data.Settings.Music ~= nil then
		enabled = data.Settings.Music and true or false
	end
end

local function dropChar()
	for _, bond in charBonds do
		bond:Disconnect()
	end
	table.clear(charBonds)
end

local function watchChar(char)
	dropChar()
	if not char then
		return
	end
	charToken += 1
	local mine = charToken
	task.spawn(function()
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
		if not hum or mine ~= charToken then
			return
		end
		char:WaitForChild("HumanoidRootPart", 10)
		if mine ~= charToken then
			return
		end
		shift("alive")
		charBonds[#charBonds + 1] = hum.Died:Connect(function()
			shift("dead")
		end)
	end)
end

function Music:Init()
	if not booted then
		booted = true
		readSetting()
		resolve()
		retune(true)
		play()
		settingConn = MusicEvent.OnClientEvent:Connect(function(val)
			enabled = val and true or false
			if LocalData.Data and LocalData.Data.Settings then
				LocalData.Data.Settings.Music = val
			end
			play()
			retune(false)
		end)
		startWatch()
	else
		play()
	end
	watchChar(me.Character or me.CharacterAdded:Wait())
end

function Music:Stop()
	charToken += 1
	dropChar()
end

return Music