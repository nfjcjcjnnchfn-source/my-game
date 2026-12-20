-- LocalScript: StarterPlayerScripts
-- Универсальный тогл-движок для кнопок Mute и Ping + счётчик FPS/Ping.

local Players         = game:GetService("Players")
local TweenService    = game:GetService("TweenService")
local SoundService    = game:GetService("SoundService")
local RunService      = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ⚙️ ПУТИ
local SCREEN_GUI_NAME = "Main"
local FRAME_NAME      = "Settings"
local PING_LABEL_NAME = "Ping"     -- TextLabel в ScreenGui "Main"

-- Анимация
local MOVE_TIME     = 0.15
local SHIFT_SCALE_X = 0.075
local PRESSED_COLOR = Color3.fromRGB(217, 83, 83)
local ANCHOR_POINT  = Vector2.new(0.5, 0.5)
local TWEEN_INFO    = TweenInfo.new(MOVE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Звук клика
local CLICK_SOUND_ID = "rbxassetid://88442833509532"
local CLICK_VOLUME   = 1.5

-- Счётчик FPS/Ping
local UPDATE_INTERVAL = 0.1

--------------------------------------------------------------------------------
-- Звук клика (один переиспользуемый Sound — дёшево для быстрых кликов)
--------------------------------------------------------------------------------
local clickSound = Instance.new("Sound")
clickSound.Name    = "UIClickSound"
clickSound.SoundId = CLICK_SOUND_ID
clickSound.Volume  = CLICK_VOLUME
clickSound.Parent  = SoundService
pcall(function() ContentProvider:PreloadAsync({ clickSound }) end)

local function playClick()
	clickSound.TimePosition = 0
	clickSound:Play()
end

--------------------------------------------------------------------------------
-- Счётчик FPS/Ping (работает только пока лейбл виден — оптимизация)
--------------------------------------------------------------------------------
local pingLabel     = nil
local fpsConn       = nil
local displayThread = nil
local frameCount    = 0
local lastClock     = os.clock()

local function startPingDisplay()
	if fpsConn then return end            -- уже запущен
	frameCount = 0
	lastClock  = os.clock()

	fpsConn = RunService.RenderStepped:Connect(function()
		frameCount += 1
	end)

	displayThread = task.spawn(function()
		while true do
			task.wait(UPDATE_INTERVAL)
			if not pingLabel then break end
			local now = os.clock()
			local dt  = now - lastClock
			local fps = (dt > 0) and math.floor(frameCount / dt + 0.5) or 0
			frameCount = 0
			lastClock  = now

			local ping = math.floor(player:GetNetworkPing() * 1000 + 0.5) -- сек -> мс
			pingLabel.Text = ("FPS: %d; Ping: %d"):format(fps, ping)
		end
	end)
end

local function stopPingDisplay()
	if fpsConn then fpsConn:Disconnect(); fpsConn = nil end
	if displayThread then task.cancel(displayThread); displayThread = nil end
end

--------------------------------------------------------------------------------
-- Действия кнопок
--------------------------------------------------------------------------------
local function muteOn()
	local m = _G.MusicController
	if m then m.pause() end
end
local function muteOff()
	local m = _G.MusicController
	if m then m.resume() end
end

local function pingOn()
	if pingLabel then
		pingLabel.Visible = true
		startPingDisplay()
	end
end
local function pingOff()
	if pingLabel then
		pingLabel.Visible = false
	end
	stopPingDisplay()
end

-- Конфиг кнопок (обе внутри Frame "Settings")
local BUTTONS = {
	{ name = "Mute", onActivate = muteOn, onDeactivate = muteOff },
	{ name = "Ping", onActivate = pingOn, onDeactivate = pingOff },
}

--------------------------------------------------------------------------------
-- Тогл-движок (персистентное состояние на каждую кнопку)
--------------------------------------------------------------------------------
local states = {}   -- [name] = { toggled, basePos, origColor, tween, conn }

local function getState(name)
	if not states[name] then states[name] = { toggled = false } end
	return states[name]
end

local function pressedPos(basePos)
	return UDim2.new(
		basePos.X.Scale + SHIFT_SCALE_X, basePos.X.Offset,
		basePos.Y.Scale, basePos.Y.Offset
	)
end

-- AnchorPoint без "съезда"
local function applyAnchorPoint(button)
	local old = button.AnchorPoint
	if old == ANCHOR_POINT then return end
	local absSize = button.AbsoluteSize
	local pos = button.Position
	local dx = (ANCHOR_POINT.X - old.X) * absSize.X
	local dy = (ANCHOR_POINT.Y - old.Y) * absSize.Y
	button.AnchorPoint = ANCHOR_POINT
	button.Position = UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
end

local function animateTo(button, st, targetPos, targetColor)
	if st.tween then st.tween:Cancel() end
	st.tween = TweenService:Create(button, TWEEN_INFO, {
		Position = targetPos,
		BackgroundColor3 = targetColor,
	})
	st.tween:Play()
end

local function onClick(cfg, button, st)
	st.toggled = not st.toggled
	if st.toggled then
		animateTo(button, st, pressedPos(st.basePos), PRESSED_COLOR)
		cfg.onActivate()
	else
		animateTo(button, st, st.basePos, st.origColor)
		cfg.onDeactivate()
	end
	playClick()
end

--------------------------------------------------------------------------------
-- Привязка
--------------------------------------------------------------------------------
local function bind()
	local screenGui = playerGui:WaitForChild(SCREEN_GUI_NAME)
	local frame     = screenGui:WaitForChild(FRAME_NAME)
	pingLabel       = screenGui:WaitForChild(PING_LABEL_NAME)

	for _, cfg in ipairs(BUTTONS) do
		local button = frame:WaitForChild(cfg.name)
		local st = getState(cfg.name)

		applyAnchorPoint(button)

		-- исходные значения запоминаем один раз (переживают ресет)
		if not st.basePos   then st.basePos   = button.Position end
		if not st.origColor then st.origColor = button.BackgroundColor3 end

		button.AutomaticSize = Enum.AutomaticSize.None -- не ужимать под текст

		-- восстановить состояние БЕЗ анимации + синхронизировать эффект
		if st.toggled then
			button.Position = pressedPos(st.basePos)
			button.BackgroundColor3 = PRESSED_COLOR
			cfg.onActivate()
		else
			button.Position = st.basePos
			button.BackgroundColor3 = st.origColor
			cfg.onDeactivate()
		end

		if st.conn then st.conn:Disconnect() end
		st.conn = button.Activated:Connect(function()
			onClick(cfg, button, st)
		end)
	end
end

bind()

-- если ScreenGui пересоздаётся при респавне — перепривязываемся,
-- состояние (toggled) сохраняется, поэтому кнопки остаются на месте.
player.CharacterAdded:Connect(function()
	task.defer(bind)
end)