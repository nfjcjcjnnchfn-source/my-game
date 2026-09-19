local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayDayNightSound = ReplicatedStorage:WaitForChild("PlayDayNightSound")

local soundIds = {
    night = "rbxassetid://89079094196786",
    morning = "rbxassetid://4096049827"
}

PlayDayNightSound.OnClientEvent:Connect(function(soundType)
    local soundId = soundIds[soundType]
    if soundId then
        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = 1
        sound.Parent = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui") or workspace
        sound:Play()
        sound.Ended:Connect(function()
            sound:Destroy()
        end)
    end
end)

