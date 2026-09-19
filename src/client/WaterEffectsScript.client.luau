local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting     = game:GetService("Lighting")

local camera    = workspace.CurrentCamera
local waterPart = workspace:WaitForChild("WaterEffectPart")

-- BlurEffect
local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

-- Звук
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://99762325649780"
sound.Volume  = 0
sound.Looped  = true
sound.Parent  = camera

-- Настройки
local BLUR_SIZE     = 24    -- сила размытия
local VOLUME_TARGET = 0.5   -- громкость под водой
local ENTER_TIME    = 0.1   -- скорость появления эффекта
local EXIT_TIME     = 0.15  -- скорость исчезновения эффекта

local isInWater = false
local blurTween
local soundTween

-- Проверка: камера внутри WaterEffectPart?
local function isCameraInside()
	local localPos = waterPart.CFrame:PointToObjectSpace(camera.CFrame.Position)
	local half     = waterPart.Size / 2

	return math.abs(localPos.X) <= half.X
		and math.abs(localPos.Y) <= half.Y
		and math.abs(localPos.Z) <= half.Z
end

-- Вход в зону воды
local function enterWater()
	if isInWater then return end
	isInWater = true

	if blurTween  then blurTween:Cancel()  end
	if soundTween then soundTween:Cancel() end

	sound:Play()

	blurTween  = TweenService:Create(
		blur,
		TweenInfo.new(ENTER_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ Size = BLUR_SIZE }
	)
	soundTween = TweenService:Create(
		sound,
		TweenInfo.new(ENTER_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ Volume = VOLUME_TARGET }
	)

	blurTween:Play()
	soundTween:Play()
end

-- Выход из зоны воды
local function exitWater()
	if not isInWater then return end
	isInWater = false

	if blurTween  then blurTween:Cancel()  end
	if soundTween then soundTween:Cancel() end

	blurTween  = TweenService:Create(
		blur,
		TweenInfo.new(EXIT_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
		{ Size = 0 }
	)
	soundTween = TweenService:Create(
		sound,
		TweenInfo.new(EXIT_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
		{ Volume = 0 }
	)

	blurTween:Play()
	soundTween:Play()

	-- Останавливаем звук после полного затухания
	soundTween.Completed:Once(function()
		if not isInWater then
			sound:Stop()
		end
	end)
end

-- Основной цикл — проверяем позицию камеры каждый кадр
RunService.RenderStepped:Connect(function()
	if isCameraInside() then
		enterWater()
	else
		exitWater()
	end
end)