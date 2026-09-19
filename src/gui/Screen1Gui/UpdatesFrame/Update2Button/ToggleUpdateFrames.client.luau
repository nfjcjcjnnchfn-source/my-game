local update2Button = script.Parent
local updatesFrame = update2Button.Parent
local screenGui = updatesFrame.Parent
local update2Frame = screenGui:FindFirstChild("Update2Frame")

update2Button.MouseButton1Click:Connect(function()
    if update2Frame then
        updatesFrame.Visible = false
        update2Frame.Visible = true
    else
        warn("ToggleUpdateFrames: 'Update2Frame' не найден в ScreenGui: " .. screenGui.Name)
    end
end)

