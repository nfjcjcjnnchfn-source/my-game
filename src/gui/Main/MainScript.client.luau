--!strict
-- Меню-панели (Teleport/Settings/Shop) + блюр + покупка геймпассов + гейт TeleportF
-- + hover/click анимации кнопок Buy + ступенчатая анимация GamepassBuy + тест-команда /gamepass

local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--========================= НАСТРОЙКИ =========================--
local DURATION = 0.15

local MAX_BLUR     = 24
local BLUR_PERCENT = 0.80
local BLUR_TARGET  = MAX_BLUR * BLUR_PERCENT

local CLOSE_GROW = 1.10

local HOVER_SOUND_ID = "rbxassetid://139800881181209"
local CLICK_SOUND_ID = "rbxassetid://88442833509532"
local MENU_VOLUME    = 1.5

local GAMEPASS_ID = 1898720210 -- геймпасс телепорта (гейт TeleportF)

local SND_SUCCESS_1 = "rbxassetid://128537772502751"
local SND_SUCCESS_2 = "rbxassetid://137628815514180"
local SND_LABEL     = "rbxassetid://17426289959"
local SND_CANCEL    = "rbxassetid://131661013076677"
local SFX_VOLUME    = 1

local GB_IMAGE_FADE  = 0.5
local GB_TEXT_DELAY  = 0.3
local GB_TEXT_FADE   = 0.15
local GB_LABEL_DELAY = 0.3
local GB_LABEL_FADE  = 0.3
local GB_HOLD        = 3
local GB_FADE_OUT    = 0.15

local NOTIF_FADE = 0.15
local NOTIF_HOLD = 1.5
local NOTIF_RISE_FRACTION = 0.5

local HOVER_TW = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CLICK_TW = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
local HOVER_STROKE_COLOR = Color3.fromRGB(255, 255, 255)
local CLICK_SHRINK = 0.9

local OWNED_COLOR = Color3.fromRGB(71, 157, 71)
local ERROR_COLOR = Color3.fromRGB(227, 92, 92)

local TEST_ADMIN = "4rwzk"

local EASE = Enum.EasingStyle.Quad
local DIR  = Enum.EasingDirection.Out
local TW = TweenInfo.new(DURATION, EASE, DIR)

local FADE_PROPS: { [string]: { string } } = {
	Frame          = { "BackgroundTransparency" },
	ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" },
	CanvasGroup    = { "GroupTransparency", "BackgroundTransparency" },
	ImageLabel     = { "ImageTransparency", "BackgroundTransparency" },
	ImageButton    = { "ImageTransparency", "BackgroundTransparency" },
	TextLabel      = { "TextTransparency", "TextStrokeTransparency", "BackgroundTransparency" },
	TextButton     = { "TextTransparency", "TextStrokeTransparency", "BackgroundTransparency" },
	TextBox        = { "TextTransparency", "TextStrokeTransparency", "BackgroundTransparency" },
	ViewportFrame  = { "ImageTransparency", "BackgroundTransparency" },
	UIStroke       = { "Transparency" },
}
local MENU_HIDE_NAMES = { "ShopF", "SettingsF", "TeleportF", "Group1", "Group2", "Group3" }

local PANEL_DEFS = {
	{ frame = "Teleport", triggerFrame = "TeleportF", triggerBtn = "Teleport" },
	{ frame = "Settings", triggerFrame = "SettingsF", triggerBtn = "Settings" },
	{ frame = "Shop",     triggerFrame = "ShopF",     triggerBtn = "Shop"     },
}
--============================================================--

local function findDeep(root: Instance, name: string): Instance
	local o = root:FindFirstChild(name, true)
	assert(o, "Не найден элемент: " .. name)
	return o
end

local mainGui = script.Parent

local menuHide: { GuiObject } = {}
for _, n in ipairs(MENU_HIDE_NAMES) do
	local o = playerGui:FindFirstChild(n, true)
	if o and o:IsA("GuiObject") then table.insert(menuHide, o) end
end

--============ ЗВУКИ ============--
local function makeSound(id: string): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = MENU_VOLUME
	s.Parent = SoundService
	return s
end
local hoverSound = makeSound(HOVER_SOUND_ID)
local clickSound = makeSound(CLICK_SOUND_ID)

local function playSound(template: Sound)
	local s = template:Clone()
	s.Parent = SoundService
	s.Ended:Once(function() s:Destroy() end)
	s:Play()
	task.delay(10, function() if s.Parent then s:Destroy() end end)
end

local function playSoundId(id: string)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = SFX_VOLUME
	s.Parent = SoundService
	s.Ended:Once(function() s:Destroy() end)
	s:Play()
	task.delay(15, function() if s.Parent then s:Destroy() end end)
end

--============ БЛЮР ============--
local blur = Lighting:FindFirstChild("TeleportBlur") :: BlurEffect
if not blur then
	blur = Instance.new("BlurEffect")
	blur.Name = "TeleportBlur"
	blur.Size = 0
	blur.Parent = Lighting
end
local blurTween: Tween?
local function tweenBlur(target: number)
	if blurTween then blurTween:Cancel() end
	blurTween = TweenService:Create(blur, TW, { Size = target })
	blurTween:Play()
end

--============ ФЕЙД / ТВИН-МЕНЕДЖЕР ============--
type FadeTarget = { inst: Instance, prop: string, original: number }

local function buildFade(root: Instance, exclude: Instance?): { FadeTarget }
	local targets: { FadeTarget } = {}
	local function excluded(inst: Instance): boolean
		if not exclude then return false end
		return inst == exclude or exclude:IsAncestorOf(inst)
	end
	local function add(inst: Instance)
		if excluded(inst) then return end
		local props = FADE_PROPS[inst.ClassName]
		if not props then return end
		for _, p in ipairs(props) do
			local ok, val = pcall(function() return (inst :: any)[p] end)
			if ok and typeof(val) == "number" then
				table.insert(targets, { inst = inst, prop = p, original = val })
			end
		end
	end
	add(root)
	for _, d in ipairs(root:GetDescendants()) do add(d) end
	return targets
end

local activeTw: { [Instance]: { [string]: Tween } } = {}
local function tweenProp(inst: Instance, prop: string, goal: any, info: TweenInfo)
	activeTw[inst] = activeTw[inst] or {}
	if activeTw[inst][prop] then activeTw[inst][prop]:Cancel() end
	local tw = TweenService:Create(inst, info, { [prop] = goal })
	activeTw[inst][prop] = tw
	tw:Play()
end

local function setInstant(list: { FadeTarget }, value: number?)
	for _, t in ipairs(list) do
		if activeTw[t.inst] and activeTw[t.inst][t.prop] then activeTw[t.inst][t.prop]:Cancel() end
		(t.inst :: any)[t.prop] = (value == nil) and t.original or value
	end
end

local function fadeTargets(list: { FadeTarget }, toOriginal: boolean, duration: number, style: Enum.EasingStyle?)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, t in ipairs(list) do
		tweenProp(t.inst, t.prop, toOriginal and t.original or 1, info)
	end
end

--============ МЕНЮ ============--
local menuTargets: { FadeTarget } = {}
for _, f in ipairs(menuHide) do
	for _, t in ipairs(buildFade(f)) do table.insert(menuTargets, t) end
end

local function setupCloseButton(closeBtn: GuiObject)
	local parent = closeBtn.Parent :: GuiObject
	local guard = 0
	while parent.AbsoluteSize.X == 0 and guard < 120 do task.wait(); guard += 1 end
	if parent.AbsoluteSize.X > 0 then
		local center = closeBtn.AbsolutePosition + closeBtn.AbsoluteSize / 2
		local rel = center - parent.AbsolutePosition
		closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		closeBtn.Position = UDim2.fromScale(rel.X / parent.AbsoluteSize.X, rel.Y / parent.AbsoluteSize.Y)
	else
		closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local baseSize = closeBtn.Size
	local tw: Tween?
	local function scale(f: number)
		if tw then tw:Cancel() end
		tw = TweenService:Create(closeBtn, TW, {
			Size = UDim2.new(baseSize.X.Scale * f, math.round(baseSize.X.Offset * f),
				baseSize.Y.Scale * f, math.round(baseSize.Y.Offset * f)),
		})
		tw:Play()
	end
	closeBtn.MouseEnter:Connect(function() playSound(hoverSound); scale(CLOSE_GROW) end)
	closeBtn.MouseLeave:Connect(function() scale(1) end)
end

local panelGroupTweens: { [string]: { Tween } } = { menu = {} }
local function fadeGroup(key: string, targets: { FadeTarget }, toOriginal: boolean)
	for _, tw in ipairs(panelGroupTweens[key] or {}) do tw:Cancel() end
	panelGroupTweens[key] = {}
	for _, t in ipairs(targets) do
		local goal = toOriginal and t.original or 1
		local tw = TweenService:Create(t.inst, TW, { [t.prop] = goal })
		table.insert(panelGroupTweens[key], tw)
		tw:Play()
	end
end

--============ ГЕЙТ TELEPORT ПО ГЕЙМПАССУ (объявлен ДО openPanel/closePanel!) ============--
local teleportBtnFrame = playerGui:FindFirstChild("TeleportF", true) :: GuiObject?
local hasTeleportPass = false
local function setTeleportAccess(has: boolean)
	hasTeleportPass = has
	if teleportBtnFrame then teleportBtnFrame.Visible = has end
end
setTeleportAccess(false)

-- восстановление видимости меню: TeleportF только при наличии пропуска
local function restoreMenuVisibility()
	for _, f in ipairs(menuHide) do
		if f == teleportBtnFrame then
			f.Visible = hasTeleportPass
		else
			f.Visible = true
		end
	end
end

--============ ОТКРЫТИЕ / ЗАКРЫТИЕ ПАНЕЛЕЙ ============--
local gen = 0
local function openPanel(panel)
	gen += 1
	for _, f in ipairs(menuHide) do f.Visible = false end
	setInstant(panel.targets, 1)
	panel.frame.Visible = true
	fadeGroup(panel.key, panel.targets, true)
	tweenBlur(BLUR_TARGET)
end
local function closePanel(panel)
	gen += 1
	local myGen = gen
	fadeGroup(panel.key, panel.targets, false)
	task.delay(DURATION, function()
		if myGen == gen then panel.frame.Visible = false end
	end)
	setInstant(menuTargets, 1)
	restoreMenuVisibility()
	fadeGroup("menu", menuTargets, true)
	tweenBlur(0)
end

--============ ИНИЦИАЛИЗАЦИЯ ПАНЕЛЕЙ ============--
local panelByKey: { [string]: any } = {}
for _, def in ipairs(PANEL_DEFS) do
	local frame = findDeep(mainGui, def.frame) :: GuiObject
	local closeBtn = findDeep(frame, "Close") :: GuiObject
	local triggerBtn = findDeep(findDeep(playerGui, def.triggerFrame), def.triggerBtn) :: GuiObject
	local panel = { key = def.frame, frame = frame, targets = buildFade(frame) }
	panelByKey[def.frame] = panel

	triggerBtn.MouseButton1Click:Connect(function()
		if def.frame == "Teleport" and not hasTeleportPass then return end
		openPanel(panel)
	end)
	closeBtn.MouseButton1Click:Connect(function()
		playSound(clickSound)
		closePanel(panel)
	end)
	setupCloseButton(closeBtn)
	frame.Visible = false
end

--============ ЭЛЕМЕНТЫ GamepassBuy ============--
local gamepassBuy   = findDeep(mainGui, "GamepassBuy") :: GuiObject
local gamepassLabel = findDeep(gamepassBuy, "GamepassLabel") :: TextLabel
local notification  = findDeep(mainGui, "Notification") :: TextLabel

local gpImage = gamepassBuy:FindFirstChildWhichIsA("ImageLabel", true)

local function inSubtree(inst: Instance, root: Instance?): boolean
	if not root then return false end
	return inst == root or root:IsAncestorOf(inst)
end

local allBuyTargets = buildFade(gamepassBuy)
local imageTargets: { FadeTarget } = {}
local textTargets: { FadeTarget } = {}
local labelTargets: { FadeTarget } = {}
for _, t in ipairs(allBuyTargets) do
	if inSubtree(t.inst, gpImage) then
		table.insert(imageTargets, t)
	elseif inSubtree(t.inst, gamepassLabel) then
		table.insert(labelTargets, t)
	else
		table.insert(textTargets, t)
	end
end

local notifTargets = buildFade(notification)
local notifBasePos = notification.Position

--============ АНИМАЦИЯ ПРАЗДНОВАНИЯ ============--
local celebGen = 0
local function runSuccessCelebration(card: any)
	celebGen += 1
	local myGen = celebGen
	playSoundId(SND_SUCCESS_1)
	playSoundId(SND_SUCCESS_2)

	if card then
		if card.label then gamepassLabel.Text = card.label end
		if card.color then gamepassLabel.TextColor3 = card.color end
	end

	setInstant(imageTargets, 1)
	setInstant(textTargets, 1)
	setInstant(labelTargets, 1)
	gamepassLabel.Visible = true
	gamepassBuy.Visible = true

	fadeTargets(imageTargets, true, GB_IMAGE_FADE)

	task.wait(GB_TEXT_DELAY)
	if myGen ~= celebGen then return end
	fadeTargets(textTargets, true, GB_TEXT_FADE, Enum.EasingStyle.Linear)

	task.wait(GB_LABEL_DELAY)
	if myGen ~= celebGen then return end
	playSoundId(SND_LABEL)
	fadeTargets(labelTargets, true, GB_LABEL_FADE, Enum.EasingStyle.Linear)

	task.wait(GB_HOLD)
	if myGen ~= celebGen then return end

	fadeTargets(allBuyTargets, false, GB_FADE_OUT)
	task.wait(GB_FADE_OUT)
	if myGen ~= celebGen then return end
	gamepassBuy.Visible = false
	gamepassLabel.Visible = false
end

local notifGen = 0
local function showNotification(text: string)
	notifGen += 1
	local myGen = notifGen
	playSoundId(SND_CANCEL)
	notification.Text = text
	notification.TextColor3 = ERROR_COLOR
	notification.Position = notifBasePos
	setInstant(notifTargets, 1)
	notification.Visible = true
	fadeTargets(notifTargets, true, NOTIF_FADE, Enum.EasingStyle.Linear)
	task.wait(NOTIF_FADE + NOTIF_HOLD)
	if myGen ~= notifGen then return end

	local risePixels = notification.AbsoluteSize.Y * NOTIF_RISE_FRACTION
	local moveInfo = TweenInfo.new(NOTIF_FADE, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
	tweenProp(notification, "Position", notifBasePos - UDim2.fromOffset(0, risePixels), moveInfo)
	fadeTargets(notifTargets, false, NOTIF_FADE, Enum.EasingStyle.Linear)
	task.wait(NOTIF_FADE)
	if myGen ~= notifGen then return end
	notification.Visible = false
	notification.Position = notifBasePos
end

--============ КАРТОЧКИ ГЕЙМПАССОВ ============--
local GAMEPASS_CARDS = {
	{ frame = "G1", passId = GAMEPASS_ID, teleport = true,
		label = "Remote Teleport", color = Color3.fromRGB(56, 126, 255) },
	{ frame = "G2", passId = 1898474288,
		label = "2X All",          color = Color3.fromRGB(255, 191, 0) },
	{ frame = "G3", passId = 1899980196,
		label = "5X All",          color = Color3.fromRGB(235, 95, 205) },
	{ frame = "G4", passId = 1899806275,
		label = "+25 Speed",       color = Color3.fromRGB(109, 193, 119) },
}

local shopFrame = panelByKey["Shop"].frame :: GuiObject
local cardByPass: { [number]: any } = {}
local cardByFrame: { [string]: any } = {}

local function setCardOwned(card: any)
	if card.owns then return end
	card.owns = true
	local btn = card.buyBtn
	btn.AutoButtonColor = false
	btn.Interactable = false
	btn.BackgroundColor3 = OWNED_COLOR
	if card.buyLabel then card.buyLabel.Text = "Owned" end
	if card.buyStroke then card.buyStroke.Thickness = 3 end
end

local function setupBuyButtonFX(card: any)
	local btn = card.buyBtn
	local stroke = card.buyStroke

	local existingScale = btn:FindFirstChildWhichIsA("UIScale")
	local uiScale: UIScale
	if existingScale and existingScale:IsA("UIScale") then
		uiScale = existingScale
	else
		uiScale = Instance.new("UIScale")
		uiScale.Scale = 1
		uiScale.Parent = btn
	end
	local baseScale = uiScale.Scale

	local strokeTween: Tween? = nil
	local function tweenStroke(thickness: number, color: Color3)
		if not stroke then return end
		if strokeTween then strokeTween:Cancel() end
		strokeTween = TweenService:Create(stroke, HOVER_TW, { Thickness = thickness, Color = color })
		strokeTween:Play()
	end

	local clickTween: Tween? = nil
	local function playClickAnim()
		if clickTween then clickTween:Cancel() end
		uiScale.Scale = baseScale
		clickTween = TweenService:Create(uiScale, CLICK_TW, { Scale = baseScale * CLICK_SHRINK })
		clickTween:Play()
	end
	card.playClickAnim = playClickAnim

	btn.MouseEnter:Connect(function()
		playSound(hoverSound)
		tweenStroke(3, HOVER_STROKE_COLOR)
	end)
	btn.MouseLeave:Connect(function()
		local restThickness = card.owns and 3 or card.baseThickness
		tweenStroke(restThickness, card.baseColor)
	end)
end

for _, def in ipairs(GAMEPASS_CARDS) do
	local frame = shopFrame:FindFirstChild(def.frame, true)
	if not frame then
		warn("[Shop] Не найден фрейм геймпасса: " .. def.frame)
		continue
	end
	local btnObj = frame:FindFirstChild("Buy", true)
	if not btnObj or not btnObj:IsA("GuiButton") then
		warn("[Shop] В " .. def.frame .. " нет кнопки Buy (GuiButton)")
		continue
	end
	local buyBtn = btnObj :: GuiButton
	local buyLabel = buyBtn:FindFirstChildWhichIsA("TextLabel", true)
	local buyStroke = buyBtn:FindFirstChildWhichIsA("UIStroke") -- UIStroke самой кнопки Buy

	local card: any = {
		passId = def.passId,
		teleport = def.teleport == true,
		label = def.label,
		color = def.color,
		buyBtn = buyBtn,
		buyLabel = buyLabel,
		buyStroke = buyStroke,
		baseThickness = buyStroke and buyStroke.Thickness or 0,
		baseColor = buyStroke and buyStroke.Color or Color3.fromRGB(255, 255, 255),
		owns = false,
	}
	cardByPass[def.passId] = card
	cardByFrame[def.frame] = card
	setupBuyButtonFX(card)

	buyBtn.MouseButton1Click:Connect(function()
		if card.owns then return end
		playSound(clickSound)
		if card.playClickAnim then card.playClickAnim() end
		closePanel(panelByKey["Shop"])
		MarketplaceService:PromptGamePassPurchase(player, def.passId)
	end)

	task.spawn(function()
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.passId)
		end)
		if ok and owns then
			setCardOwned(card)
			if card.teleport then setTeleportAccess(true) end
		end
	end)
end

--============ ТЕСТ-КОМАНДА /gamepass (только 4rwzk) ============--
local TextChatService = game:GetService("TextChatService")
local lastTestCmd = 0

local function handleGamepassTest(message: string)
	if player.Name ~= TEST_ADMIN then return end

	local tokens = {}
	for w in string.gmatch(message, "%S+") do
		table.insert(tokens, w)
	end
	if #tokens < 3 or string.lower(tokens[1]) ~= "/gamepass" then return end

	local now = os.clock()
	if now - lastTestCmd < 0.3 then return end
	lastTestCmd = now

	local card = cardByFrame[string.upper(tokens[2])]
	if not card then return end

	local mode = string.lower(tokens[3])
	if mode == "buy" then
		task.spawn(function() runSuccessCelebration(card) end)
	elseif mode == "cancel" then
		showNotification("The purchase was canceled")
	end
end

player.Chatted:Connect(handleGamepassTest)
pcall(function()
	TextChatService.SendingMessage:Connect(function(msg)
		handleGamepassTest(msg.Text)
	end)
end)

--============ ЗАВЕРШЕНИЕ ПОКУПКИ ============--
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, wasPurchased)
	if plr ~= player then return end
	local card = cardByPass[passId]
	if not card then return end
	if wasPurchased then
		setCardOwned(card)
		if card.teleport then setTeleportAccess(true) end
		task.spawn(function() runSuccessCelebration(card) end)
	else
		showNotification("The purchase was canceled")
	end
end)

--============ ГЕЙТ ПО АТРИБУТУ ============--
local PASS_ATTR = "HasGamepass_" .. GAMEPASS_ID
if player:GetAttribute(PASS_ATTR) == true then setTeleportAccess(true) end
player:GetAttributeChangedSignal(PASS_ATTR):Connect(function()
	if player:GetAttribute(PASS_ATTR) == true then setTeleportAccess(true) end
end)

--============ СТАРТОВОЕ СОСТОЯНИЕ ============--
gamepassBuy.Visible = false
gamepassLabel.Visible = false
notification.Visible = false
blur.Size = 0