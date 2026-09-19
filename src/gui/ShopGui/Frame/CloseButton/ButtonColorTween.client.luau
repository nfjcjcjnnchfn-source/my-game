local TweenService = game:GetService("TweenService")
local button = script.Parent

local hoverColor = Color3.fromRGB(223, 56, 50)
local originalColor = button.BackgroundColor3

local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)

button.MouseEnter:Connect(function()
    local hoverTween = TweenService:Create(button, tweenInfo, {BackgroundColor3 = hoverColor})
    hoverTween:Play()
end)

button.MouseLeave:Connect(function()
    local leaveTween = TweenService:Create(button, tweenInfo, {BackgroundColor3 = originalColor})
    leaveTween:Play()
end)

