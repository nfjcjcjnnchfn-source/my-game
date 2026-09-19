local TweenService = game:GetService("TweenService")
local button = script.Parent
local shopGui = button.Parent
local targetButton = shopGui:FindFirstChild("Tween1Button")

if targetButton then
    local originalPosition = button.Position
    local originalSize = button.Size

    local tweenInfo = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    button.MouseEnter:Connect(function()
        local goal = {
            Position = targetButton.Position,
            Size = targetButton.Size
        }
        local tween = TweenService:Create(button, tweenInfo, goal)
        tween:Play()
    end)

    button.MouseLeave:Connect(function()
        local goal = {
            Position = originalPosition,
            Size = originalSize
        }
        local tween = TweenService:Create(button, tweenInfo, goal)
        tween:Play()
    end)
end

