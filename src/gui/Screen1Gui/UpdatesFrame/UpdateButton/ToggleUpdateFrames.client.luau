local updateButton = script.Parent
local updatesFrame = updateButton.Parent
local screenGui = updatesFrame.Parent
local updateFrame = screenGui:FindFirstChild("UpdateFrame")

updateButton.MouseButton1Click:Connect(function()
    if updateFrame then
        updatesFrame.Visible = false
        updateFrame.Visible = true
    else
        warn("ToggleUpdateFrames: 'UpdateFrame' не найден в ScreenGui: " .. screenGui.Name)
    end
end)

