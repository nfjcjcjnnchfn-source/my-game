local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayTouchSound = ReplicatedStorage:WaitForChild("PlayTouchSound")

local soundId = "rbxassetid://898059911"
local soundName = "TouchMusic"

local character = script.Parent
local sound = character:FindFirstChild(soundName)

if not sound then
    sound = Instance.new("Sound")
    sound.Name = soundName
    sound.SoundId = soundId
    sound.Looped = true
    sound.Volume = 1
    sound.Parent = character
end

PlayTouchSound.OnClientEvent:Connect(function(shouldPlay)
    if shouldPlay then
        sound:Play()
    else
        sound:Stop()
    end
end)

