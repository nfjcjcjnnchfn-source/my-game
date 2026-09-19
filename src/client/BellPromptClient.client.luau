local ReplicatedStorage = game:GetService("ReplicatedStorage")
local playEvent = ReplicatedStorage:WaitForChild("OtherEvents"):WaitForChild("PlayBellSoundLocal")

playEvent.OnClientEvent:Connect(function()
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://3270235822"
    local player = game:GetService("Players").LocalPlayer
    local parent = player:FindFirstChild("PlayerGui") or workspace
    sound.Parent = parent
    sound.TimePosition = 0
    sound:Play()
    task.wait(1)
    sound:Stop()
    sound:Destroy()
end)

