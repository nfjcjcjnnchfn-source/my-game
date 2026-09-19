local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local closeButton = script.Parent
local updatesFrame = closeButton.Parent

local frameClosedStateName = "UpdatesFrameHasBeenClosed"

-- Функция для проверки и установки видимости при запуске скрипта
local function checkInitialVisibility()
    if not LocalPlayer then
        -- Подождать, если LocalPlayer еще не доступен (маловероятно в StarterGui, но безопасно)
        LocalPlayer = Players.LocalPlayerAdded:Wait()
    end

    local hasClosedValue = LocalPlayer:FindFirstChild(frameClosedStateName)
    if hasClosedValue and hasClosedValue:IsA("BoolValue") and hasClosedValue.Value == true then
        updatesFrame.Visible = false
    else
        -- По умолчанию Frame видим, если не было закрыто ранее.
        -- Если UpdateFrame.Visible изначально false по дизайну, эту строку можно убрать.
        -- Но так как пользователь сказал "как должно быть изначально", предполагаем, что оно видимо.
        -- updateFrame.Visible = true -- Это не нужно, если Frame уже видим по умолчанию.
    end
end

-- Обработчик нажатия кнопки
closeButton.MouseButton1Click:Connect(function()
	updatesFrame.Visible = false

    if not LocalPlayer then return end -- Дополнительная проверка

    local hasClosedValue = LocalPlayer:FindFirstChild(frameClosedStateName)
    if not hasClosedValue then
        hasClosedValue = Instance.new("BoolValue")
        hasClosedValue.Name = frameClosedStateName
        hasClosedValue.Parent = LocalPlayer
    end
    hasClosedValue.Value = true
end)

-- Проверить начальную видимость
checkInitialVisibility()

