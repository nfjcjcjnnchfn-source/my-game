local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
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
local INTRO_FADE = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local FOLDER_NAME = "LocalSoundStorage"
local SOUND_NAME = "Music_Sound"
local GATE_ATTRIBUTE = "LoadingActive"
local WAIT_TIME = 10

local Music = {}
Music.RestartOnSpawn = false

local track
local fade
local booted = false
local enabled = true
local phase = "alive"
local charToken = 0
local charBonds = {}
local soundBonds = {}
local settingConn
local gateConn
local spawnConn
local intro = false

local function gated(): boolean
	return me:GetAttribute(GATE_ATTRIBUTE) == true
end

local function resolve(): Sound?
	if track and track.Parent then
		return track
	end

	local box = SoundService:FindFirstChild(FOLDER_NAME) or SoundService:WaitForChild(FOLDER_NAME, WAIT_TIME)
	local found = box and (box:FindFirstChild(SOUND_NAME) or box:WaitForChild(SOUND_NAME, WAIT_TIME))

	if found and found:IsA("Sound") then
		track = found
		track.Looped = true
	else
		track = nil
	end

	return track
end

local function targets(): (number, number)
	if not enabled or gated() then
		return 0, phase == "dead" and DEATH_SPEED or BASE_SPEED
	end

	if phase == "dead" then
		return DEATH_VOLUME, DEATH_SPEED
	end

	return BASE_VOLUME, BASE_SPEED
end

local function retune(snap: boolean, info: TweenInfo?)
	local sound = resolve()
	if not sound then
		return
	end

	if fade then
		fade:Cancel()
		fade = nil
	end

	local vol, speed = targets()

	if snap then
		sound.Volume = vol
		sound.PlaybackSpeed = speed
		return
	end

	fade = TweenService:Create(sound, info or FADE, { Volume = vol, PlaybackSpeed = speed })
	fade:Play()
end

local function play()
	local sound = resolve()
	if not sound or not enabled or gated() then
		return
	end

	sound.Looped = true

	if sound.IsPlaying then
		return
	end

	if not pcall(function()
			sound:Resume()
		end) or not sound.IsPlaying then
		pcall(function()
			sound:Play()
		end)
	end
end

local function hold()
	local sound = resolve()
	if not sound then
		return
	end

	if fade then
		fade:Cancel()
		fade = nil
	end

	sound.Volume = 0

	if sound.IsPlaying then
		pcall(function()
			sound:Pause()
		end)
	end
end

local function dropSound()
	for _, bond in soundBonds do
		bond:Disconnect()
	end
	table.clear(soundBonds)
end

local function watchSound()
	dropSound()

	local sound = resolve()
	if not sound then
		return
	end

	soundBonds[#soundBonds + 1] = sound:GetPropertyChangedSignal("IsPlaying"):Connect(function()
		if sound.IsPlaying or not enabled or gated() then
			return
		end
		task.defer(play)
	end)

	soundBonds[#soundBonds + 1] = sound.Ended:Connect(function()
		task.defer(play)
	end)

	soundBonds[#soundBonds + 1] = sound.AncestryChanged:Connect(function()
		if sound.Parent then
			return
		end
		track = nil
		task.defer(function()
			if resolve() then
				watchSound()
				play()
				retune(true)
			end
		end)
	end)
end

local function shift(next: string)
	if phase == next then
		return
	end
	phase = next
	retune(false)
end

local function release()
	if not gated() then
		if intro then
			return
		end
		intro = true
		play()
		retune(false, INTRO_FADE)
		return
	end

	intro = false
	hold()
end

local function readSetting()
	if not LocalData.IsLoaded then
		local budget = WAIT_TIME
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

local function watchChar(char: Instance?)
	dropChar()

	if not char then
		return
	end

	charToken += 1
	local mine = charToken

	task.spawn(function()
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", WAIT_TIME)
		if not hum or mine ~= charToken or not char.Parent then
			return
		end

		char:WaitForChild("HumanoidRootPart", WAIT_TIME)
		if mine ~= charToken or not char.Parent then
			return
		end

		if hum.Health > 0 then
			shift("alive")
		end

		charBonds[#charBonds + 1] = hum.Died:Connect(function()
			if mine ~= charToken then
				return
			end
			shift("dead")
		end)
	end)
end

function Music:Init()
	if booted then
		release()
		watchChar(me.Character)
		return
	end

	booted = true

	readSetting()
	resolve()
	watchSound()
	retune(true)

	settingConn = MusicEvent.OnClientEvent:Connect(function(val)
		enabled = val and true or false

		if LocalData.Data and LocalData.Data.Settings then
			LocalData.Data.Settings.Music = val
		end

		if enabled then
			play()
		end

		retune(false)
	end)

	gateConn = me:GetAttributeChangedSignal(GATE_ATTRIBUTE):Connect(release)

	spawnConn = me.CharacterAdded:Connect(function(char)
		watchChar(char)
	end)

	release()
	watchChar(me.Character)
end

function Music:OnCharacterAdded(char)
	release()
	watchChar(char)
end

function Music:Stop()
	charToken += 1
	dropChar()
end

function Music:Destroy()
	charToken += 1
	dropChar()
	dropSound()

	if settingConn then
		settingConn:Disconnect()
		settingConn = nil
	end

	if gateConn then
		gateConn:Disconnect()
		gateConn = nil
	end

	if spawnConn then
		spawnConn:Disconnect()
		spawnConn = nil
	end

	if fade then
		fade:Cancel()
		fade = nil
	end

	booted = false
	intro = false
	track = nil
end

return Music