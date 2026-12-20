-- LocalScript: StarterPlayerScripts
-- Случайная последовательность Sound из Workspace.Sounds с плавным затуханием.
-- Поддерживает паузу/возобновление с запоминанием момента (переживает ресет игрока).

local Workspace    = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local soundsFolder = Workspace:WaitForChild("Sounds")
local FADE_TIME = 2
local POLL_WAIT = 0.05

local sounds = {}
for _, child in ipairs(soundsFolder:GetChildren()) do
	if child:IsA("Sound") then
		local target = child.Volume
		if target <= 0 then target = 1 end
		table.insert(sounds, { instance = child, targetVolume = target })
		child.Looped  = false
		child.Playing = false
		child.Volume  = 0
	end
end

assert(#sounds >= 4,
	("Workspace.Sounds должен содержать минимум 4 Sound, найдено: %d"):format(#sounds))

local lastIndex    = nil
local currentSound = nil
local currentTween = nil
local isPaused     = false

-- Публичный контроллер (виден скрипту кнопки через _G, оба на клиенте)
local MusicController = {}

function MusicController.pause()
	if isPaused then return end
	isPaused = true
	if currentTween then currentTween:Pause() end          -- ставим фейд на паузу (не сбрасывая)
	if currentSound and currentSound.IsPlaying then
		currentSound:Pause()                                -- запоминает TimePosition
	end
end

function MusicController.resume()
	if not isPaused then return end
	isPaused = false
	if currentSound then currentSound:Resume() end          -- продолжит с того же места
	if currentTween then currentTween:Play() end            -- досыграет фейд
end

function MusicController.isPaused()
	return isPaused
end

_G.MusicController = MusicController

local function pickNextIndex()
	local idx
	repeat idx = math.random(1, #sounds) until idx ~= lastIndex
	return idx
end

local function fadeTo(sound, targetVolume, duration)
	local tween = TweenService:Create(
		sound,
		TweenInfo.new(duration, Enum.EasingStyle.Linear),
		{ Volume = targetVolume }
	)
	currentTween = tween
	tween:Play()
	if isPaused then tween:Pause() end     -- если поставили на паузу прямо в этот момент
	tween.Completed:Wait()
	if currentTween == tween then currentTween = nil end
end

local function playSound(soundData)
	local sound = soundData.instance
	currentSound = sound
	sound.Volume = 0
	sound.TimePosition = 0
	sound:Play()
	if isPaused then sound:Pause() end

	local ended = false
	local conn = sound.Ended:Connect(function() ended = true end)

	fadeTo(sound, soundData.targetVolume, FADE_TIME)

	while not ended do
		task.wait(POLL_WAIT)
	end
	conn:Disconnect()

	fadeTo(sound, 0, FADE_TIME)
	sound:Stop()
	currentSound = nil
end

while true do
	local idx = pickNextIndex()
	lastIndex = idx
	playSound(sounds[idx])
end