local RunService = game:GetService("RunService")

-- Убеждаемся, что скрипт находится внутри UIGradient
local uiGradient = script.Parent
if not uiGradient:IsA("UIGradient") then
	warn("Скрипт должен находиться внутри объекта UIGradient!")
	return
end

-- === НАСТРОЙКИ ВРЕМЕНИ (в секундах) ===
local baseDuration = 5   -- Базовое время: 1 круг за 5 секунд
local fastDuration = 4   -- Ускорение: 1 круг за 4 секунды (на 1 сек быстрее)
local slowDurationMin = 6 -- Замедление: от 6 секунд (на 1 сек медленнее)
local slowDurationMax = 8 -- Замедление: до 8 секунд (на 3 сек медленнее)

-- === ПЕРЕМЕННЫЕ СОСТОЯНИЯ ===
local currentDuration = baseDuration -- Текущее время круга
local targetDuration = baseDuration  -- Целевое время, к которому мы плавно идем
local currentAngle = 0               -- Текущий угол поворота

-- Переменные для таймера смены скорости
local nextChangeTime = os.clock() + math.random(3, 6)
local transitionSpeed = 1.5 -- Насколько быстро меняется скорость (настрой по вкусу)

-- Основной цикл обновления
RunService.Heartbeat:Connect(function(deltaTime)
	local now = os.clock()

	-- Проверяем, не пора ли изменить целевую скорость
	if now >= nextChangeTime then
		local randomChoice = math.random(1, 3)

		if randomChoice == 1 then
			-- Становится быстрее
			targetDuration = fastDuration
		elseif randomChoice == 2 then
			-- Становится медленнее (от 6 до 8 секунд)
			targetDuration = math.random(slowDurationMin * 10, slowDurationMax * 10) / 10
		else
			-- Возврат к базовой скорости
			targetDuration = baseDuration
		end

		-- Планируем следующую смену скорости через случайное время (от 4 до 8 секунд)
		nextChangeTime = now + math.random(4, 8)
	end

	-- Плавно меняем текущую скорость к целевой (Frame-rate independent Lerp)
	-- Это гарантирует, что ускорение/замедление будет очень плавным
	local lerpFactor = 1 - math.exp(-transitionSpeed * deltaTime)
	currentDuration = currentDuration + (targetDuration - currentDuration) * lerpFactor

	-- Вычисляем, на сколько градусов нужно повернуть за этот кадр
	-- 360 градусов / текущее время круга * время кадра
	local degreesPerSecond = 360 / currentDuration
	currentAngle = currentAngle + (degreesPerSecond * deltaTime)

	-- Ограничиваем угол, чтобы числа не стали слишком огромными со временем
	-- (Используем модуль 360, чтобы угол всегда был в пределах 0-360)
	currentAngle = currentAngle % 360

	-- Применяем угол к градиенту
	uiGradient.Rotation = currentAngle
end)