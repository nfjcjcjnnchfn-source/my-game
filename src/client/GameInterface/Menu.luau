return function(rootGui)
	local tweenService = game:GetService("TweenService")
	local soundService = game:GetService("SoundService")
	local lighting = game:GetService("Lighting")
	local players = game:GetService("Players")
	local marketplaceService = game:GetService("MarketplaceService")
	local player = players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local duration = 0.15

	local maxBlur     = 24
	local blurPercent = 0.80
	local blurTarget  = maxBlur * blurPercent

	local closeGrow = 1.10

	local hoverSoundId = "rbxassetid://139800881181209"
	local clickSoundId = "rbxassetid://88442833509532"
	local menuVolume    = 1.5

	local gamepassId = 1898720210

	local sndSuccess1 = "rbxassetid://128537772502751"
	local sndSuccess2 = "rbxassetid://137628815514180"
	local sndLabel     = "rbxassetid://17426289959"
	local sndCancel    = "rbxassetid://131661013076677"
	local sfxVolume    = 1

	local gbImageFade  = 0.5
	local gbTextDelay  = 0.3
	local gbTextFade   = 0.15
	local gbLabelDelay = 0.3
	local gbLabelFade  = 0.3
	local gbHold        = 3
	local gbFadeOut    = 0.15

	local notifFade = 0.15
	local notifHold = 1.5
	local notifRiseFraction = 0.5

	local hoverTw = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local clickTw = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	local hoverStrokeColor = Color3.fromRGB(255, 255, 255)
	local clickShrink = 0.9

	local ownedColor = Color3.fromRGB(71, 157, 71)
	local errorColor = Color3.fromRGB(227, 92, 92)

	local ease = Enum.EasingStyle.Quad
	local dir  = Enum.EasingDirection.Out
	local transitionInfo = TweenInfo.new(duration, ease, dir)

	local fadeProps = {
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
	local menuHideNames = { "ShopF", "SettingsF", "TeleportF", "Group1", "Group2", "Group3" }

	local panelDefs = {
		{ frame = "Teleport", triggerFrame = "TeleportF", triggerBtn = "Teleport" },
		{ frame = "Settings", triggerFrame = "SettingsF", triggerBtn = "Settings" },
		{ frame = "Shop",     triggerFrame = "ShopF",     triggerBtn = "Shop"     },
	}

	local function findDeep(root, name)
		local o = root:FindFirstChild(name, true)
		assert(o, "Не найден элемент: " .. name)
		return o
	end

	local mainGui = rootGui

	local menuHide = {}
	for _, n in ipairs(menuHideNames) do
		local o = playerGui:FindFirstChild(n, true)
		if o and o:IsA("GuiObject") then table.insert(menuHide, o) end
	end

	local function makeSound(id)
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = menuVolume
		s.Parent = soundService
		return s
	end
	local hoverSound = makeSound(hoverSoundId)
	local clickSound = makeSound(clickSoundId)

	local function playSound(template)
		local s = template:Clone()
		s.Parent = soundService
		s.Ended:Once(function() s:Destroy() end)
		s:Play()
		task.delay(10, function() if s.Parent then s:Destroy() end end)
	end

	local function playSoundId(id)
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = sfxVolume
		s.Parent = soundService
		s.Ended:Once(function() s:Destroy() end)
		s:Play()
		task.delay(15, function() if s.Parent then s:Destroy() end end)
	end

	local blur = lighting:FindFirstChild("TeleportBlur")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "TeleportBlur"
		blur.Size = 0
		blur.Parent = lighting
	end
	local blurTween
	local function tweenBlur(target)
		if blurTween then blurTween:Cancel() end
		blurTween = tweenService:Create(blur, transitionInfo, { Size = target })
		blurTween:Play()
	end

	local function buildFade(root, exclude)
		local targets = {}
		local function excluded(inst)
			if not exclude then return false end
			return inst == exclude or exclude:IsAncestorOf(inst)
		end
		local function add(inst)
			if excluded(inst) then return end
			local props = fadeProps[inst.ClassName]
			if not props then return end
			for _, p in ipairs(props) do
				local ok, val = pcall(function() return (inst)[p] end)
				if ok and typeof(val) == "number" then
					table.insert(targets, { inst = inst, prop = p, original = val })
				end
			end
		end
		add(root)
		for _, d in ipairs(root:GetDescendants()) do add(d) end
		return targets
	end

	local activeTw = {}
	local function tweenProp(inst, prop, goal, info)
		activeTw[inst] = activeTw[inst] or {}
		if activeTw[inst][prop] then activeTw[inst][prop]:Cancel() end
		local tw = tweenService:Create(inst, info, { [prop] = goal })
		activeTw[inst][prop] = tw
		tw:Play()
	end

	local function setInstant(list, value)
		for _, t in ipairs(list) do
			if activeTw[t.inst] and activeTw[t.inst][t.prop] then activeTw[t.inst][t.prop]:Cancel() end
			(t.inst)[t.prop] = (value == nil) and t.original or value
		end
	end

	local function fadeTargets(list, toOriginal, duration, style)
		local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, t in ipairs(list) do
			tweenProp(t.inst, t.prop, toOriginal and t.original or 1, info)
		end
	end

	local menuTargets = {}
	for _, f in ipairs(menuHide) do
		for _, t in ipairs(buildFade(f)) do table.insert(menuTargets, t) end
	end

	local function setupCloseButton(closeBtn)
		local parent = closeBtn.Parent
		local guard = 0
		while parent.AbsoluteSize.X == 0 and guard < 120 do task.wait(); guard = guard + 1 end
		if parent.AbsoluteSize.X > 0 then
			local center = closeBtn.AbsolutePosition + closeBtn.AbsoluteSize / 2
			local rel = center - parent.AbsolutePosition
			closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
			closeBtn.Position = UDim2.fromScale(rel.X / parent.AbsoluteSize.X, rel.Y / parent.AbsoluteSize.Y)
		else
			closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		end
		local baseSize = closeBtn.Size
		local tw
		local function scale(f)
			if tw then tw:Cancel() end
			tw = tweenService:Create(closeBtn, transitionInfo, {
				Size = UDim2.new(baseSize.X.Scale * f, math.round(baseSize.X.Offset * f),
					baseSize.Y.Scale * f, math.round(baseSize.Y.Offset * f)),
			})
			tw:Play()
		end
		closeBtn.MouseEnter:Connect(function() playSound(hoverSound); scale(closeGrow) end)
		closeBtn.MouseLeave:Connect(function() scale(1) end)
	end

	local panelGroupTweens = { menu = {} }
	local function fadeGroup(key, targets, toOriginal)
		for _, tw in ipairs(panelGroupTweens[key] or {}) do tw:Cancel() end
		panelGroupTweens[key] = {}
		for _, t in ipairs(targets) do
			local goal = toOriginal and t.original or 1
			local tw = tweenService:Create(t.inst, transitionInfo, { [t.prop] = goal })
			table.insert(panelGroupTweens[key], tw)
			tw:Play()
		end
	end

	local currentPanel
	local teleportBtnFrame = playerGui:FindFirstChild("TeleportF", true)
	local hasTeleportPass = false
	local function setTeleportAccess(has)
		has = has and not player:GetAttribute("PassesPaused")
		hasTeleportPass = has
		if teleportBtnFrame then teleportBtnFrame.Visible = has and not currentPanel end
	end
	setTeleportAccess(false)

	local function restoreMenuVisibility()
		for _, f in ipairs(menuHide) do
			if f == teleportBtnFrame then
				f.Visible = hasTeleportPass
			else
				f.Visible = true
			end
		end
	end

	local function openPanel(panel)
		if currentPanel and currentPanel ~= panel then currentPanel.frame.Visible = false end
		currentPanel = panel
		for _, f in ipairs(menuHide) do f.Visible = false end
		setInstant(panel.targets, 1)
		panel.frame.Visible = true
		fadeGroup(panel.key, panel.targets, true)
		tweenBlur(blurTarget)
	end
	local function closePanel(panel)
		if currentPanel ~= panel then return end
		currentPanel = nil
		fadeGroup(panel.key, panel.targets, false)
		task.delay(duration, function()
			if currentPanel ~= panel then panel.frame.Visible = false end
		end)
		setInstant(menuTargets, 1)
		restoreMenuVisibility()
		fadeGroup("menu", menuTargets, true)
		tweenBlur(0)
	end

	local panelByKey = {}
	for _, def in ipairs(panelDefs) do
		local frame = mainGui:FindFirstChild(def.frame) or findDeep(mainGui, def.frame)
		local closeBtn = findDeep(frame, "Close")
		local triggerBtn = findDeep(findDeep(playerGui, def.triggerFrame), def.triggerBtn)
		local panel = { key = def.frame, frame = frame, targets = buildFade(frame, def.frame == "Teleport" and frame:FindFirstChild("Lock2", true) or nil) }
		panelByKey[def.frame] = panel

		triggerBtn.Activated:Connect(function()
			if def.frame == "Teleport" and not hasTeleportPass then return end
			openPanel(panel)
		end)
		closeBtn.Activated:Connect(function()
			playSound(clickSound)
			closePanel(panel)
		end)
		setupCloseButton(closeBtn)
		frame.Visible = false
	end

	local gamepassBuy   = findDeep(mainGui, "GamepassBuy")
	local gamepassLabel = findDeep(gamepassBuy, "GamepassLabel")
	local notification  = findDeep(mainGui, "Notification")

	local gpImage = gamepassBuy:FindFirstChildWhichIsA("ImageLabel", true)

	local function inSubtree(inst, root)
		if not root then return false end
		return inst == root or root:IsAncestorOf(inst)
	end

	local allBuyTargets = buildFade(gamepassBuy)
	local imageTargets = {}
	local textTargets = {}
	local labelTargets = {}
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

	local celebGen = 0
	local function runSuccessCelebration(card)
		celebGen = celebGen + 1
		local myGen = celebGen
		playSoundId(sndSuccess1)
		playSoundId(sndSuccess2)

		if card then
			if card.label then gamepassLabel.Text = card.label end
			if card.color then gamepassLabel.TextColor3 = card.color end
		end

		setInstant(imageTargets, 1)
		setInstant(textTargets, 1)
		setInstant(labelTargets, 1)
		gamepassLabel.Visible = true
		gamepassBuy.Visible = true

		fadeTargets(imageTargets, true, gbImageFade)

		task.wait(gbTextDelay)
		if myGen ~= celebGen then return end
		fadeTargets(textTargets, true, gbTextFade, Enum.EasingStyle.Linear)

		task.wait(gbLabelDelay)
		if myGen ~= celebGen then return end
		playSoundId(sndLabel)
		fadeTargets(labelTargets, true, gbLabelFade, Enum.EasingStyle.Linear)

		task.wait(gbHold)
		if myGen ~= celebGen then return end

		fadeTargets(allBuyTargets, false, gbFadeOut)
		task.wait(gbFadeOut)
		if myGen ~= celebGen then return end
		gamepassBuy.Visible = false
		gamepassLabel.Visible = false
	end

	local notifGen = 0
	local function showNotification(text,info)
		notifGen = notifGen + 1
		local myGen = notifGen
		if not info then playSoundId(sndCancel) end
		notification.Text = text
		notification.TextColor3 = info and Color3.fromRGB(102,231,255) or errorColor
		notification.Position = notifBasePos
		setInstant(notifTargets, 1)
		notification.Visible = true
		fadeTargets(notifTargets, true, notifFade, Enum.EasingStyle.Linear)
		task.wait(notifFade + notifHold)
		if myGen ~= notifGen then return end

		local risePixels = notification.AbsoluteSize.Y * notifRiseFraction
		local moveInfo = TweenInfo.new(notifFade, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
		tweenProp(notification, "Position", notifBasePos - UDim2.fromOffset(0, risePixels), moveInfo)
		fadeTargets(notifTargets, false, notifFade, Enum.EasingStyle.Linear)
		task.wait(notifFade)
		if myGen ~= notifGen then return end
		notification.Visible = false
		notification.Position = notifBasePos
	end

	local gamepassCards = {
		{ frame = "G1", passId = gamepassId, teleport = true,
			label = "Remote Teleport", color = Color3.fromRGB(56, 126, 255) },
		{ frame = "G2", passId = 1898474288,
			label = "Cash ×2 + boosts",          color = Color3.fromRGB(255, 191, 0) },
		{ frame = "G3", passId = 1899980196,
			label = "Cash ×5 + boosts",          color = Color3.fromRGB(235, 95, 205) },
		{ frame = "G4", passId = 1899806275,
			label = "+25 Speed",       color = Color3.fromRGB(109, 193, 119) },
	}

	local shopFrame = panelByKey["Shop"].frame
	local cardByPass = {}

	local function setCardOwned(card)
		if card.owns then return end
		card.owns = true
		local btn = card.buyBtn
		btn.AutoButtonColor = false
		btn.Interactable = false
		btn.BackgroundColor3 = ownedColor
		if card.buyLabel then card.buyLabel.Text = player:GetAttribute("PassesPaused") and "Paused" or "Owned" end
		if card.buyStroke then card.buyStroke.Thickness = 3 end
	end

	local function setupBuyButtonFX(card)
		local btn = card.buyBtn
		local stroke = card.buyStroke

		local existingScale = btn:FindFirstChildWhichIsA("UIScale")
		local uiScale
		if existingScale and existingScale:IsA("UIScale") then
			uiScale = existingScale
		else
			uiScale = Instance.new("UIScale")
			uiScale.Scale = 1
			uiScale.Parent = btn
		end
		local baseScale = uiScale.Scale

		local strokeTween = nil
		local function tweenStroke(thickness, color)
			if not stroke then return end
			if strokeTween then strokeTween:Cancel() end
			strokeTween = tweenService:Create(stroke, hoverTw, { Thickness = thickness, Color = color })
			strokeTween:Play()
		end

		local clickTween = nil
		local function playClickAnim()
			if clickTween then clickTween:Cancel() end
			uiScale.Scale = baseScale
			clickTween = tweenService:Create(uiScale, clickTw, { Scale = baseScale * clickShrink })
			clickTween:Play()
		end
		card.playClickAnim = playClickAnim

		btn.MouseEnter:Connect(function()
			playSound(hoverSound)
			tweenStroke(3, hoverStrokeColor)
		end)
		btn.MouseLeave:Connect(function()
			local restThickness = card.owns and 3 or card.baseThickness
			tweenStroke(restThickness, card.baseColor)
		end)
	end

	local function showOffer(card,buy)
		local config = require(game:GetService("ReplicatedStorage"):WaitForChild("AscensionBalance"))
		local id = card.passId == 1898474288 and 2 or 5
		local other = id == 2 and 1899980196 or 1898474288
		local second = cardByPass[other]
		if player:GetAttribute("HasGamepass_"..other) or (second and second.owns) then id = 6 end
		local factors = config.passes[id]
		if mainGui:FindFirstChild("BoostPreview") then return end
		local frame = Instance.new("Frame")
		frame.Name = "BoostPreview"
		frame.AnchorPoint = Vector2.new(0.5,0.5)
		frame.Position = UDim2.fromScale(0.5,0.5)
		frame.Size = UDim2.fromScale(0.78,0.68)
		frame.BackgroundColor3 = Color3.fromRGB(51,35,50)
		frame.ZIndex = 200
		frame.Active = true
		local size = Instance.new("UISizeConstraint")
		size.MaxSize = Vector2.new(470,320)
		size.Parent = frame
		local function decorate(item)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0,12)
			corner.Parent = item
		end
		decorate(frame)
		local function text(class,label,x,y,w,h)
			local item = Instance.new(class)
			item.Position = UDim2.fromScale(x,y)
			item.Size = UDim2.fromScale(w,h)
			item.Font = Enum.Font.GothamBold
			item.TextColor3 = Color3.new(1,1,1)
			item.TextScaled = true
			item.Text = label
			item.ZIndex = 201
			item.BackgroundTransparency = 1
			item.Parent = frame
			return item
		end
		text("TextLabel","Currency multipliers",0.05,0.06,0.9,0.11)
		text("TextLabel",id == 6 and "Both passes together" or "Pass bonuses after purchase",0.08,0.21,0.84,0.07)
		text("TextLabel",("Cash ×%g    Prestige ×%g\nMega ×%g    Super ×%g    Ultra ×%g"):format(table.unpack(factors)),0.05,0.31,0.9,0.25)
		text("TextLabel","Completion time depends on how you play.",0.06,0.6,0.88,0.065)
		for index,name in ipairs({"Cancel","Continue"}) do
			local item = text("TextButton",name,0.06+(index-1)*0.46,0.75,0.42,0.16)
			item.BackgroundTransparency = 0
			item.BackgroundColor3 = index == 1 and Color3.fromRGB(76,88,119) or Color3.fromRGB(45,146,101)
			decorate(item)
			item.Activated:Connect(function()
				frame:Destroy()
				if index == 2 and not card.owns and not player:GetAttribute("PassesPaused") then buy() end
			end)
		end
		frame.Parent = mainGui
	end

	local function bindCard(def)
		local frame = shopFrame:FindFirstChild(def.frame, true)
		if not frame then
			warn("[Shop] Не найден фрейм геймпасса: " .. def.frame)
			return
		end
		local btnObj = frame:FindFirstChild("Buy", true)
		if not btnObj or not btnObj:IsA("GuiButton") then
			warn("[Shop] В " .. def.frame .. " нет кнопки Buy (GuiButton)")
			return
		end
		if def.frame == "G2" or def.frame == "G3" then
			for _, item in ipairs(frame:GetDescendants()) do
				if item:IsA("TextLabel") or item:IsA("TextButton") then
					local raw = item.Text:lower():gsub("%s+","")
					if raw:match("^[25]xall") or raw:match("^x[25]all") then item.Text = def.label end
				end
			end
		end
		local buyBtn = btnObj
		local buyLabel = buyBtn:FindFirstChildWhichIsA("TextLabel", true)
		local buyStroke = buyBtn:FindFirstChildWhichIsA("UIStroke")

		local card = {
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

		setupBuyButtonFX(card)

		buyBtn.Activated:Connect(function()
			if card.owns or player:GetAttribute("PassesPaused") then return end
			playSound(clickSound)
			if card.playClickAnim then card.playClickAnim() end
			local function buy()
				if player:GetAttribute("PassesPaused") then return end
				closePanel(panelByKey["Shop"])
				marketplaceService:PromptGamePassPurchase(player,def.passId)
			end
			if def.frame == "G2" or def.frame == "G3" then showOffer(card,buy) else buy() end
		end)

		task.spawn(function()
			local ok, owns = pcall(function()
				return marketplaceService:UserOwnsGamePassAsync(player.UserId, def.passId)
			end)
			if ok and owns then
				setCardOwned(card)
				if card.teleport then setTeleportAccess(true) end
			end
		end)
	end

	for _, def in ipairs(gamepassCards) do bindCard(def) end

	marketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, wasPurchased)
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

	local passAttr = "HasGamepass_" .. gamepassId
	local function syncPasses()
		local paused = player:GetAttribute("PassesPaused") == true
		local card = cardByPass[gamepassId]
		setTeleportAccess(player:GetAttribute(passAttr) == true or (card and card.owns) or false)
		if paused then
			local preview = mainGui:FindFirstChild("BoostPreview")
			if preview then preview:Destroy() end
			if currentPanel == panelByKey["Teleport"] then closePanel(currentPanel) end
		end
		for _,item in pairs(cardByPass) do
			item.buyBtn.Interactable = not paused and not item.owns
			if item.owns and item.buyLabel then item.buyLabel.Text = paused and "Paused" or "Owned" end
		end
	end
	for _, id in ipairs({1898474288,1899980196}) do
		local attribute = "HasGamepass_"..id
		local function syncOwned()
			local card = cardByPass[id]
			if card and player:GetAttribute(attribute) then setCardOwned(card) end
		end
		player:GetAttributeChangedSignal(attribute):Connect(syncOwned)
		syncOwned()
	end
	player:GetAttributeChangedSignal(passAttr):Connect(syncPasses)
	player:GetAttributeChangedSignal("PassesPaused"):Connect(syncPasses)
	syncPasses()
	local guided = false
	game:GetService("ReplicatedStorage"):WaitForChild("ButtonEvent").OnClientEvent:Connect(function(action,text,award)
		if action == "MegaBought" and award == "UltraPrestige" and not guided then
			guided = true
			showNotification("Rebuild Mega and Super in World 1 for faster Cash.",true)
		end
		if action == "ProfileNotice" then showNotification(text,true) end
	end)

	gamepassBuy.Visible = false
	gamepassLabel.Visible = false
	notification.Visible = false
	blur.Size = 0
end