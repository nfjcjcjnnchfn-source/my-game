--!strict
-- Плавные ховер-анимации Shop / Settings / Teleport + звуки

local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
Players.LocalPlayer:WaitForChild("PlayerGui")

--========================= НАСТРОЙКИ =========================--
local DURATION   = 0.15   -- длительность всех анимаций
local GROW       = 1.10   -- +10% размер кнопки при наведении на неё
local SHRINK     = 0.95   -- -5% размер реагирующей кнопки при сдвиге
local MOVE_BTN   = 0.10   -- 10% сдвиг кнопки по Y (вниз/вверх)
local INFO_MOVE  = 0.05   -- базовый 5% сдвиг Info вправо
local INFO_GROW  = 1.04   -- лёгкое незаметное увеличение Info в конце

-- Отдельные множители сдвига для каждого Info
local INFO_MULT = {
	shop     = 13,  -- Group1
	settings = 17.25,  -- Group2
	teleport = 16.5,  -- Group3  (поставь своё значение)
}

-- Звуки
local HOVER_SOUND_ID = "rbxassetid://139800881181209"
local CLICK_SOUND_ID = "rbxassetid://88442833509532"
local SOUND_VOLUME   = 1.5

local EASE = Enum.EasingStyle.Quad
local DIR  = Enum.EasingDirection.Out
local TW      = TweenInfo.new(DURATION, EASE, DIR)
local TW_INFO = TweenInfo.new(DURATION * 0.5, EASE, DIR, 0, false, DURATION * 0.5)

-- Реакции: [наведённая кнопка][реагирующая] = "up" | "down"
local REACTIONS = {
	shop     = { settings = "down", teleport = "down" }, -- Shop: обе вниз
	settings = { shop = "up",       teleport = "down" }, -- Settings: Shop вверх, Teleport вниз
	teleport = { shop = "up",       settings = "up"   }, -- Teleport: обе вверх
}
--============================================================--

local gui = script.Parent

local function req(parent: Instance, name: string): Instance
	local o = parent:FindFirstChild(name)
	assert(o, "Не найден элемент: " .. name)
	return o
end

-- Контейнеры
local frames = {
	shop     = req(gui, "ShopF"),
	settings = req(gui, "SettingsF"),
	teleport = req(gui, "TeleportF"),
}
local infoGroups = {
	shop     = req(gui, "Group1"),
	settings = req(gui, "Group2"),
	teleport = req(gui, "Group3"),
}
local btnNames = {
	shop = "Shop", settings = "Settings", teleport = "Teleport",
}

--============ УТИЛИТЫ ============--
local function scaleSize(u: UDim2, f: number): UDim2
	return UDim2.new(u.X.Scale * f, math.round(u.X.Offset * f), u.Y.Scale * f, math.round(u.Y.Offset * f))
end

local function movePos(u: UDim2, dx: number, dy: number): UDim2
	return UDim2.new(u.X.Scale + dx, u.X.Offset, u.Y.Scale + dy, u.Y.Offset)
end

-- AnchorPoint = (0.5,0.5) с сохранением визуальной позиции (чтобы не съехал)
local function anchorCenter(o: GuiObject)
	local parent = o.Parent
	if not (parent and parent:IsA("GuiObject")) then
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		return
	end
	local guard = 0
	while parent.AbsoluteSize.X == 0 and guard < 120 do
		task.wait(); guard += 1
	end
	local pPos, pSize = parent.AbsolutePosition, parent.AbsoluteSize
	if pSize.X == 0 or pSize.Y == 0 then
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		return
	end
	local center = o.AbsolutePosition + o.AbsoluteSize / 2
	local rel = center - pPos
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = UDim2.fromScale(rel.X / pSize.X, rel.Y / pSize.Y)
end

--============ ЗВУКИ ============--
local function makeSound(id: string): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = SOUND_VOLUME
	s.Parent = SoundService
	return s
end
local hoverSound = makeSound(HOVER_SOUND_ID)
local clickSound = makeSound(CLICK_SOUND_ID)

local function playSound(template: Sound) -- с перекрытием для быстрых событий
	local s = template:Clone()
	s.Parent = SoundService
	s.Ended:Once(function() s:Destroy() end)
	s:Play()
	task.delay(10, function() if s.Parent then s:Destroy() end end)
end

--============ СБОРКА ДАННЫХ ============--
type BtnData = { btn: GuiObject, glow: ImageLabel, pos: UDim2, size: UDim2 }
type InfoData = { obj: GuiObject, owner: string, mult: number, pos: UDim2, size: UDim2 }

local buttons: { [string]: BtnData } = {}
local infos: { InfoData } = {}
local managed: { Instance } = {}

for name, frame in pairs(frames) do
	local btn  = req(frame, btnNames[name]) :: GuiObject
	local glow = req(frame, "Glow") :: ImageLabel
	anchorCenter(btn)
	anchorCenter(glow)
	glow.ImageTransparency = 1
	buttons[name] = { btn = btn, glow = glow, pos = btn.Position, size = btn.Size }
	table.insert(managed, btn)
	table.insert(managed, glow)
end

for name, group in pairs(infoGroups) do
	local info = req(group, "Info") :: GuiObject
	anchorCenter(info)
	table.insert(infos, {
		obj = info, owner = name, mult = INFO_MULT[name] or 1,
		pos = info.Position, size = info.Size,
	})
	table.insert(managed, info)
end

--============ УПРАВЛЕНИЕ TWEEN'АМИ ============--
local active: { [Instance]: { Tween } } = {}
for _, o in ipairs(managed) do active[o] = {} end

local function cancelAll()
	for _, o in ipairs(managed) do
		for _, tw in ipairs(active[o]) do tw:Cancel() end
		active[o] = {}
	end
end

local function play(o: Instance, tweenInfo: TweenInfo, goal: { [string]: any })
	local tw = TweenService:Create(o, tweenInfo, goal)
	table.insert(active[o], tw)
	tw:Play()
end

--============ ЕДИНОЕ СОСТОЯНИЕ ============--
-- state: "shop" | "settings" | "teleport" | "none"
local function setState(state: string)
	cancelAll()
	local reaction = REACTIONS[state]

	for name, b in pairs(buttons) do
		if name == state then
			-- наведённая кнопка: растёт, позиция неизменна
			play(b.btn, TW, { Size = scaleSize(b.size, GROW), Position = b.pos })
		else
			local dir = reaction and reaction[name]
			if dir then
				local dy = (dir == "up") and -MOVE_BTN or MOVE_BTN
				play(b.btn, TW, { Size = scaleSize(b.size, SHRINK), Position = movePos(b.pos, 0, dy) })
			else
				play(b.btn, TW, { Size = b.size, Position = b.pos })
			end
		end
		play(b.glow, TW, { ImageTransparency = (name == state) and 0 or 1 })
	end

	for _, info in ipairs(infos) do
		if info.owner == state then
			play(info.obj, TW, { Position = movePos(info.pos, INFO_MOVE * info.mult, 0) })
			play(info.obj, TW_INFO, { Size = scaleSize(info.size, INFO_GROW) })
		else
			play(info.obj, TW, { Position = info.pos })
			play(info.obj, TW, { Size = info.size })
		end
	end
end

--============ СОБЫТИЯ ============--
local hovered: string? = nil

for name, b in pairs(buttons) do
	b.btn.MouseEnter:Connect(function()
		hovered = name
		playSound(hoverSound)
		setState(name)
	end)
	b.btn.MouseLeave:Connect(function()
		if hovered == name then
			hovered = nil
			setState("none")
		end
	end)
	b.btn.MouseButton1Click:Connect(function()
		playSound(clickSound)
	end)
end