local button = script.Parent
local TweenService = game:GetService("TweenService")

-- Проверяем, что родитель действительно GuiObject и имеет свойство Size
if not button:IsA("GuiObject") then
    warn("ResizeOnHover script's parent is not a GuiObject:", button)
    return
end

local originalSize = button.Size
local scaleFactor = 1.3
local animationTime = 0.3 -- Продолжительность анимации в секундах

-- Информация для анимации
local tweenInfo = TweenInfo.new(
    animationTime,
    Enum.EasingStyle.Quad, -- Стиль анимации (можно изменить на другие, например, Sine, Bounce, Elastic)
    Enum.EasingDirection.Out -- Направление анимации (In, Out, InOut)
)

local currentTween = nil -- Для отслеживания текущей анимации

button.MouseEnter:Connect(function()
    if currentTween then
        currentTween:Cancel() -- Отменяем предыдущую анимацию, если она есть
    end
    
    local targetXScale = originalSize.X.Scale * scaleFactor
    local targetXOffset = originalSize.X.Offset * scaleFactor
    local targetYScale = originalSize.Y.Scale * scaleFactor
    local targetYOffset = originalSize.Y.Offset * scaleFactor
    
    local targetSize = UDim2.new(targetXScale, targetXOffset, targetYScale, targetYOffset)
    
    currentTween = TweenService:Create(button, tweenInfo, {Size = targetSize})
    currentTween:Play()
end)

button.MouseLeave:Connect(function()
    if currentTween then
        currentTween:Cancel() -- Отменяем предыдущую анимацию, если она есть
    end
    
    currentTween = TweenService:Create(button, tweenInfo, {Size = originalSize})
    currentTween:Play()
end)

