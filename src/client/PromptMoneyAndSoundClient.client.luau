local ReplicatedStorage = game:GetService("ReplicatedStorage")
local OtherEvents = ReplicatedStorage:WaitForChild("OtherEvents")
local PlayPromptSound = OtherEvents:WaitForChild("PlayPromptSound")

local SOUND_ID = "rbxassetid://111773238101465"

PlayPromptSound.OnClientEvent:Connect(function()
    local player = game.Players.LocalPlayer
    local character = player.Character or player.CharacterAdded:Wait()
    local sound = Instance.new("Sound")
    sound.SoundId = SOUND_ID
    sound.Volume = 1
    sound.Parent = workspace
    sound:Play()
    sound.Ended:Connect(function()
        sound:Destroy()
    end)
end)

