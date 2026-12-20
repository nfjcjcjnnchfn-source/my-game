-- LocalScript: StarterPlayerScripts
-- Редактор громкости: шкала (CanvasGroup "Group"), Previous/Next (±25%),
-- TextLabel "Volume", карусель точек Anim1/Anim2 с клонами,
-- звук клика + наведения, hover/click FX. Цикл, оптимизация под быстрые клики.

local Players         = game:GetService("Players")
local TweenService    = game:GetService("TweenService")
local SoundService    = game:GetService("SoundService")
local Workspace       = game:GetService("Workspace")
local ContentProvider = game:GetService("ContentProvider")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--------------------------------------------------------------------------------
-- ⚙️ ПУТИ
--------------------------------------------------------------------------------
local SCREEN_GUI_NAME = "Main"
local FRAME_NAME      = "Settings"
local GROUP_NAME      = "Group"      -- CanvasGroup со шкалой
local FILL_FRAME_NAME = nil          -- имя Frame-заливки внутри Group (nil = первый Frame)
local VOLUME_LABEL    = "Volume"
local PREV_NAME       = "Previous"
local NEXT_NAME       = "Next"
local ANIM1_NAME      = "Anim1"
local ANIM2_NAME      = "Anim2"

--------------------------------------------------------------------------------
-- ⚙️ ПАРАМЕТРЫ
--------------------------------------------------------------------------------
local STEP_PERCENT = 25
local ANIM_TIME    = 0.25
local SPAWN_SCALE  = 0.4   -- во сколько раз клон стартует меньше малой точки (появление)
local EASE = TweenInfo.new(ANIM_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Звуки кнопок шкалы
local CLICK_SOUND_ID = "rbxassetid://88442833509532"
local CLICK_VOLUME   = 1.5
local HOVER_SOUND_ID = "rbxassetid://139800881181209"
local HOVER_VOLUME   = 1

-- FX кнопок Previous/Next
local HOVER_SCALE = 1.10   -- +10% при наведении
local CLICK_SCALE = 0.95   -- -5% от оригинала при нажатии
local HOVER_TIME  = 0.15
local CLICK_TIME  = 0.10

--------------------------------------------------------------------------------
-- Персистентное состояние (StarterPlayerScripts переживает ресет)
--------------------------------------------------------------------------------
local volume       = 100
local baseFillSize = nil   -- размер заливки при 100% (запоминаем один раз)
local musicGroup   = nil

-- ссылки на текущий GUI (обновляются в bind)
local fillFrame, volumeLabel
local anim1, anim2, dotParent

-- геометрия/стили точек (пересчитывается в bind из текущих Anim1/Anim2)
local centerPos, STEP, bigSize, smallSize, colorBig, colorSmall, tBig, tSmall

local dots = {}  -- { {label=ImageLabel, slot=int}, ... } — «осевшее» состояние

-- FX
local fxBase  = {}  -- [name] = базовый Size кнопки (запоминаем один раз)
local fxConns = {}  -- hover/click подключения (чистим при rebind)

--------------------------------------------------------------------------------
-- Утилиты UDim2
--------------------------------------------------------------------------------
local function addU(a, b)
	return UDim2.new(a.X.Scale+b.X.Scale, a.X.Offset+b.X.Offset,
		a.Y.Scale+b.Y.Scale, a.Y.Offset+b.Y.Offset)
end
local function mulU(a, k)
	return UDim2.new(a.X.Scale*k, a.X.Offset*k, a.Y.Scale*k, a.Y.Offset*k)
end
local function subU(a, b)
	return UDim2.new(a.X.Scale-b.X.Scale, a.X.Offset-b.X.Offset,
		a.Y.Scale-b.Y.Scale, a.Y.Offset-b.Y.Offset)
end
local function scaleSize(base, f)
	return UDim2.new(base.X.Scale*f, base.X.Offset*f, base.Y.Scale*f, base.Y.Offset*f)
end
local function slotPos(i)
	return addU(centerPos, mulU(STEP, i))
end

-- AnchorPoint без визуального «съезда»
local function applyAnchor(inst, anchor)
	if inst.AnchorPoint == anchor then return end
	local absSize = inst.AbsoluteSize
	local pos = inst.Position
	local dx = (anchor.X - inst.AnchorPoint.X) * absSize.X
	local dy = (anchor.Y - inst.AnchorPoint.Y) * absSize.Y
	inst.AnchorPoint = anchor
	inst.Position = UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
end

--------------------------------------------------------------------------------
-- Звуки
--------------------------------------------------------------------------------
local clickSound = Instance.new("Sound")
clickSound.Name    = "VolumeClickSound"
clickSound.SoundId = CLICK_SOUND_ID
clickSound.Volume  = CLICK_VOLUME
clickSound.Parent  = SoundService

local hoverSound = Instance.new("Sound")
hoverSound.Name    = "VolumeHoverSound"
hoverSound.SoundId = HOVER_SOUND_ID
hoverSound.Volume  = HOVER_VOLUME
hoverSound.Parent  = SoundService
pcall(function() ContentProvider:PreloadAsync({ clickSound, hoverSound }) end)

local function playSound(s)
	s.TimePosition = 0
	s:Play()
end

--------------------------------------------------------------------------------
-- Твин-движок с мгновенной финализацией (защита от быстрых кликов)
--------------------------------------------------------------------------------
local activeTweens = {}

local function tweenTo(inst, goal, destroy)
	local tw = TweenService:Create(inst, EASE, goal)
	table.insert(activeTweens, { tween = tw, inst = inst, goal = goal, destroy = destroy })
	if destroy then
		tw.Completed:Connect(function()
			if inst and inst.Parent then inst:Destroy() end
		end)
	end
	tw:Play()
end

-- Мгновенно завершает все текущие твины: осевшие -> в цель, удаляемые -> Destroy
local function finalize()
	local list = activeTweens
	activeTweens = {}
	for _, r in ipairs(list) do
		r.tween:Cancel()
		if r.destroy then
			if r.inst and r.inst.Parent then r.inst:Destroy() end
		elseif r.inst and r.inst.Parent then
			for k, v in pairs(r.goal) do
				r.inst[k] = v
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Точки-карусель
--------------------------------------------------------------------------------
local function isBig(slot) return slot == 0 end

local function dotGoal(slot)
	return {
		Position          = slotPos(slot),
		Size              = isBig(slot) and bigSize or smallSize,
		ImageColor3       = isBig(slot) and colorBig or colorSmall,
		ImageTransparency = isBig(slot) and tBig or tSmall,
	}
end

local function newDot()
	local d = anim1:Clone()   -- один шаблон; размер/цвет задаём явно
	d.Name = "DotClone"
	d.Visible = true
	d.Parent = dotParent
	return d
end

local function setNow(label, goal)
	for k, v in pairs(goal) do label[k] = v end
end

local function clearDots()
	finalize()
	for _, dd in ipairs(dots) do
		if dd.label and dd.label.Parent then dd.label:Destroy() end
	end
	dots = {}
end

-- Какие слоты заняты для данной громкости (детерминированно, для init/ресета)
local function slotsForVolume(vol)
	if vol >= 100 then return { -1, 0 }        -- справа пусто
	elseif vol <= 0 then return { 0, 1 }       -- слева пусто
	else return { -1, 0, 1 } end
end

local function buildDots(vol)
	clearDots()
	for _, slot in ipairs(slotsForVolume(vol)) do
		local d = newDot()
		setNow(d, dotGoal(slot))
		table.insert(dots, { label = d, slot = slot })
	end
end

-- shift = +1 (Previous, точки едут вправо) или -1 (Next, влево)
local function animateDots(shift, newVol)
	finalize()
	local kept = {}
	for _, dd in ipairs(dots) do
		local ns = dd.slot + shift
		if ns >= -1 and ns <= 1 then
			dd.slot = ns
			tweenTo(dd.label, dotGoal(ns), false)
			table.insert(kept, dd)
		else
			-- покидает окно: уезжает дальше, уменьшается и гаснет -> Destroy
			tweenTo(dd.label, {
				Position          = slotPos(ns),
				Size              = mulU(smallSize, SPAWN_SCALE),
				ImageTransparency = 1,
			}, true)
		end
	end

	-- новый клон на входящей стороне (кроме крайних состояний)
	local enterSlot = (shift > 0) and -1 or 1
	local spawn = true
	if shift > 0 and newVol <= 0   then spawn = false end   -- 0%   -> слева пусто
	if shift < 0 and newVol >= 100 then spawn = false end   -- 100% -> справа пусто
	if spawn then
		local d = newDot()
		local g = dotGoal(enterSlot)
		setNow(d, {
			Position          = g.Position,
			Size              = mulU(smallSize, SPAWN_SCALE),
			ImageColor3       = g.ImageColor3,
			ImageTransparency = 1,
		})
		tweenTo(d, g, false)  -- плавно появляется и растёт до малой точки
		table.insert(kept, { label = d, slot = enterSlot })
	end

	dots = kept
end

--------------------------------------------------------------------------------
-- Шкала + лейбл + реальная громкость
--------------------------------------------------------------------------------
local function fillGoal(vol)
	local k = vol / 100
	return { Size = UDim2.new(
		baseFillSize.X.Scale * k, baseFillSize.X.Offset * k,
		baseFillSize.Y.Scale,     baseFillSize.Y.Offset) }
end

local function setVolume(vol, animate)
	if volumeLabel then volumeLabel.Text = vol .. "%" end
	if animate then
		if fillFrame  then tweenTo(fillFrame, fillGoal(vol), false) end
		if musicGroup then tweenTo(musicGroup, { Volume = vol/100 }, false) end
	else
		if fillFrame  then setNow(fillFrame, fillGoal(vol)) end
		if musicGroup then musicGroup.Volume = vol/100 end
	end
end

--------------------------------------------------------------------------------
-- Действия кликов
--------------------------------------------------------------------------------
local function onPrevious()
	if volume <= 0 then return end          -- уже минимум — ничего не двигаем
	local newVol = volume - STEP_PERCENT
	animateDots(1, newVol)                   -- точки вправо
	setVolume(newVol, true)
	volume = newVol
end

local function onNext()
	if volume >= 100 then return end        -- уже максимум — ничего не двигаем
	local newVol = volume + STEP_PERCENT
	animateDots(-1, newVol)                  -- точки влево
	setVolume(newVol, true)
	volume = newVol
end

--------------------------------------------------------------------------------
-- FX кнопок (наведение / нажатие), защита от быстрых наведений и кликов
--------------------------------------------------------------------------------
local function setupButtonFX(button, onClick)
	local name = button.Name
	if not fxBase[name] then fxBase[name] = button.Size end
	local base = fxBase[name]

	applyAnchor(button, Vector2.new(0.5, 0.5)) -- масштаб из центра, без съезда

	local st = { hovering = false, clicking = false, tween = nil }

	local function to(factor, dur, onDone)
		if st.tween then st.tween:Cancel() end
		local tw = TweenService:Create(
			button,
			TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = scaleSize(base, factor) }
		)
		st.tween = tw
		if onDone then
			tw.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed then onDone() end
			end)
		end
		tw:Play()
	end

	table.insert(fxConns, button.MouseEnter:Connect(function()
		st.hovering = true
		playSound(hoverSound)
		if not st.clicking then to(HOVER_SCALE, HOVER_TIME) end
	end))

	table.insert(fxConns, button.MouseLeave:Connect(function()
		st.hovering = false
		if not st.clicking then to(1.0, HOVER_TIME) end
	end))

	table.insert(fxConns, button.Activated:Connect(function()
		playSound(clickSound)
		st.clicking = true
		to(CLICK_SCALE, CLICK_TIME, function()                 -- усадка за 0.1 c
			st.clicking = false
			to(st.hovering and HOVER_SCALE or 1.0, CLICK_TIME)  -- возврат за 0.1 c
		end)
		if onClick then onClick() end
	end))
end

--------------------------------------------------------------------------------
-- SoundGroup для музыки (масштаб громкости, без правок скрипта музыки)
--------------------------------------------------------------------------------
local function ensureSoundGroup()
	if musicGroup then return end
	musicGroup = SoundService:FindFirstChild("MusicVolumeGroup")
	if not musicGroup then
		musicGroup = Instance.new("SoundGroup")
		musicGroup.Name = "MusicVolumeGroup"
		musicGroup.Volume = volume / 100
		musicGroup.Parent = SoundService
	end
	local folder = Workspace:WaitForChild("Sounds")
	for _, s in ipairs(folder:GetChildren()) do
		if s:IsA("Sound") then s.SoundGroup = musicGroup end
	end
	folder.ChildAdded:Connect(function(c)
		if c:IsA("Sound") then c.SoundGroup = musicGroup end
	end)
end

--------------------------------------------------------------------------------
-- Привязка (переживает ресет: volume/baseFillSize сохраняются)
--------------------------------------------------------------------------------
local function bind()
	local screenGui = playerGui:WaitForChild(SCREEN_GUI_NAME)
	local frame     = screenGui:WaitForChild(FRAME_NAME)
	local group     = frame:WaitForChild(GROUP_NAME)

	fillFrame = FILL_FRAME_NAME and group:WaitForChild(FILL_FRAME_NAME)
		or group:FindFirstChildWhichIsA("Frame")
	volumeLabel = frame:FindFirstChild(VOLUME_LABEL, true)
	anim1 = frame:FindFirstChild(ANIM1_NAME, true)
	anim2 = frame:FindFirstChild(ANIM2_NAME, true)
	local prevBtn = frame:FindFirstChild(PREV_NAME, true)
	local nextBtn = frame:FindFirstChild(NEXT_NAME, true)

	task.wait() -- дождаться раскладки, чтобы AbsoluteSize был корректен

	-- AnchorPoint шкале (слева-центр, чтобы «убывала влево» и не съезжала)
	if fillFrame then applyAnchor(fillFrame, Vector2.new(0, 0.5)) end
	if not baseFillSize then baseFillSize = fillFrame.Size end

	-- AnchorPoint точкам по центру — ровная анимация роста/сжатия
	applyAnchor(anim1, Vector2.new(0.5, 0.5))
	applyAnchor(anim2, Vector2.new(0.5, 0.5))

	-- геометрия и стили из оригиналов
	centerPos  = anim1.Position
	STEP       = subU(anim1.Position, anim2.Position)  -- один слот вправо (реальный зазор)
	bigSize    = anim1.Size
	smallSize  = anim2.Size
	colorBig   = anim1.ImageColor3
	colorSmall = anim2.ImageColor3
	tBig       = anim1.ImageTransparency
	tSmall     = anim2.ImageTransparency
	dotParent  = anim1.Parent

	-- оригиналы прячем, работаем клонами (свободно создаём/удаляем)
	anim1.Visible = false
	anim2.Visible = false

	ensureSoundGroup()

	-- восстановить визуал под текущую громкость (без анимации)
	buildDots(volume)
	setVolume(volume, false)

	-- FX + клики кнопок
	for _, c in ipairs(fxConns) do c:Disconnect() end
	fxConns = {}
	setupButtonFX(prevBtn, onPrevious)
	setupButtonFX(nextBtn, onNext)
end

bind()
player.CharacterAdded:Connect(function()
	task.defer(bind)
end)