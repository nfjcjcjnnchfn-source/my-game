local closeButton = script.Parent
local update2Frame = closeButton.Parent
local screenGui = update2Frame.Parent
local updatesFrame = screenGui:FindFirstChild("UpdatesFrame")

closeButton.MouseButton1Click:Connect(function()
    if updatesFrame then
        update2Frame.Visible = false
        updatesFrame.Visible = true
    else
        warn("ToggleUpdatesFrames: 'UpdatesFrame' не найден в ScreenGui: " .. screenGui.Name)
    end
end)

