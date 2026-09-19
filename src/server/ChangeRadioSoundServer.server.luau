local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RADIO_NAME = "Radio"
local SOUND_NAME = "Play"

local function setRadioSound(soundId)
    local radio = Workspace:FindFirstChild(RADIO_NAME)
    if not radio then return end

    local sound = radio:FindFirstChild(SOUND_NAME)
    if not sound then
        sound = Instance.new("Sound")
        sound.Name = SOUND_NAME
        sound.Parent = radio
    end

    sound.SoundId = "rbxassetid://" .. tostring(soundId)
    sound:Stop()
    sound:Play()
end

ReplicatedStorage:WaitForChild("ChangeRadioSound").OnServerEvent:Connect(function(player, soundId)
    setRadioSound(soundId)
end)

