local ReplicatedStorage = game:GetService("ReplicatedStorage")

local likeButton = script.Parent
local frame = likeButton.Parent
local countLabel = frame:FindFirstChild("CountLabel")
local restartButton = frame:FindFirstChild("RestartButton")

local incrementEvent = ReplicatedStorage:WaitForChild("IncrementLikeCountEvent")
local resetEvent = ReplicatedStorage:WaitForChild("ResetLikeCountEvent")
local updateClientEvent = ReplicatedStorage:WaitForChild("UpdateLikeCountClientEvent")

-- Check if CountLabel exists and is a TextLabel
if not countLabel then
    warn("LikeHandler: CountLabel not found under Frame: " .. frame:GetFullName())
    return
end

if not countLabel:IsA("TextLabel") then
    warn("LikeHandler: Instance named 'CountLabel' is not a TextLabel. It is a " .. countLabel.ClassName)
    return
end

-- Set initial text as a placeholder, server will update it
countLabel.Text = "0" 

likeButton.MouseButton1Click:Connect(function()
    incrementEvent:FireServer()
end)

-- Check if RestartButton exists and is an ImageButton
if not restartButton then
    warn("LikeHandler: RestartButton not found under Frame: " .. frame:GetFullName())
elseif not restartButton:IsA("ImageButton") then
    warn("LikeHandler: Instance named 'RestartButton' is not an ImageButton. It is a " .. restartButton.ClassName)
else
    restartButton.MouseButton1Click:Connect(function()
        resetEvent:FireServer()
    end)
end

-- Listen for updates from the server
updateClientEvent.OnClientEvent:Connect(function(newCount)
    if countLabel and countLabel:IsA("TextLabel") then
        countLabel.Text = tostring(newCount)
    end
end)

