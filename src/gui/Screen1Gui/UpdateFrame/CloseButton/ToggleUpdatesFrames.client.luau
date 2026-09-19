local closeButton = script.Parent
local updateFrame = closeButton.Parent
local screenGui = updateFrame.Parent
local updatesFrame = screenGui:FindFirstChild("UpdatesFrame")

closeButton.MouseButton1Click:Connect(function()
    if updatesFrame then
        updateFrame.Visible = false
        updatesFrame.Visible = true
    else
        warn("ToggleUpdatesFrames: 'UpdatesFrame' не найден в ScreenGui: " .. screenGui.Name)
    end
end)

