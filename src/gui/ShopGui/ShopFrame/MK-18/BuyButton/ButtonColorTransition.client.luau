local button = script.Parent
local TweenService = game:GetService("TweenService")

local originalColor = button.BackgroundColor3
local targetColor = Color3.fromRGB(212, 16, 35)
local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)

local function changeColor()
    -- Tween to target color
    local tweenToTarget = TweenService:Create(button, tweenInfo, {BackgroundColor3 = targetColor})
    tweenToTarget:Play()
    tweenToTarget.Completed:Wait()

    -- Wait for 0.3 seconds
    task.wait(0.3)

    -- Tween back to original color
    local tweenToOriginal = TweenService:Create(button, tweenInfo, {BackgroundColor3 = originalColor})
    tweenToOriginal:Play()
end

button.MouseButton1Click:Connect(changeColor)

