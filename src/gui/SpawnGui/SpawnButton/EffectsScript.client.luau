local button = script.Parent
local stroke = button:WaitForChild("UIStroke")
local TweenService = game:GetService("TweenService")

-- === Настройки ===
local tweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- === Сохраняем ИСХОДНУЮ позицию ===
local originalPosition = button.Position
local originalSize = button.Size

-- === Создаём UIScale ТОЛЬКО в коде ===
local scale = Instance.new("UIScale")
scale.Scale = 1
scale.Parent = button

-- === Устанавливаем AnchorPoint для роста во все стороны ===
button.AnchorPoint = Vector2.new(0.5, 0.5)
-- Пересчитываем позицию, чтобы кнопка была на том же месте
button.Position = UDim2.new(
	originalPosition.X.Scale + originalSize.X.Scale / 2,
	originalPosition.X.Offset + originalSize.X.Offset / 2,
	originalPosition.Y.Scale + originalSize.Y.Scale / 2,
	originalPosition.Y.Offset + originalSize.Y.Offset / 2
)

-- === Функция проигрывания звука ===
local function playSound(id, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = volume
	sound.Parent = button
	sound:Play()
	game:GetService("Debris"):AddItem(sound, 2)
end

-- === Контроль твинов ===
local activeTweens = {}
local function playTween(object, properties)
	if activeTweens[object] then
		activeTweens[object]:Cancel()
	end
	local tween = TweenService:Create(object, tweenInfo, properties)
	activeTweens[object] = tween
	tween:Play()
end

-- === Наведение ===
button.MouseEnter:Connect(function()
	playSound("139800881181209", 3) -- Громкость 3

	playTween(stroke, {
		Transparency = 0.3
	})

	playTween(button, {
		ImageTransparency = 0
	})

	playTween(scale, {
		Scale = 1.15 -- Увеличение на 15%
	})
end)

-- === Увод курсора ===
button.MouseLeave:Connect(function()
	playTween(stroke, {
		Transparency = 0.3
	})

	playTween(button, {
		ImageTransparency = 0.3
	})

	playTween(scale, {
		Scale = 1 -- Возврат к исходному размеру
	})
end)

-- === Клик ===
button.MouseButton1Click:Connect(function()
	playSound("139009780109934", 1.8) -- Звук клика с громкостью 1.8
end)