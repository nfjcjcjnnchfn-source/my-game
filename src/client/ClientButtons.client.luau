local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.GameConfig)
local ButtonEvent = ReplicatedStorage:WaitForChild("ButtonEvent")

local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera

local CurrencySet = {}
for _, c in ipairs(GameConfig.Currencies) do
	CurrencySet[c] = true
end

-- Звуки
local loopedSound = Instance.new("Sound")
loopedSound.SoundId = "rbxassetid://14810387808"
loopedSound.Volume = 0
loopedSound.Looped = true
loopedSound.Parent = workspace

local oneShotSound = Instance.new("Sound")
oneShotSound.SoundId = "rbxassetid://80736831159506"
oneShotSound.Volume = 1
oneShotSound.Parent = workspace

-- === G-аттачмент с частицами (локально, виден только этому игроку) ===
-- ВАЖНО: не блокируем скрипт, если "G" ещё нет / его вообще нет.
local gTemplate = ReplicatedStorage:FindFirstChild("G")
if not gTemplate then
	task.spawn(function()
		gTemplate = ReplicatedStorage:WaitForChild("G", 10)
		if not gTemplate then
			warn("[ClientButtons] Attachment 'G' не найден в ReplicatedStorage — эффект частиц отключён, кнопки работают как обычно.")
		end
	end)
end

local SECTION_COLORS = {
	Cash          = Color3.fromRGB(99, 188, 99),
	Prestige      = Color3.fromRGB(80, 112, 188),
	MegaPrestige  = Color3.fromRGB(168, 63, 63),
	SuperPrestige = Color3.fromRGB(229, 179, 0),
	UltraPrestige = Color3.fromRGB(171, 104, 229),
}
local ULTRA_S_COLOR = Color3.fromRGB(230, 89, 139)

local gAttachment = nil
local gParticles = {}

local function setupGAttachment(hrp)
	if not gTemplate then return end
	if gAttachment then
		gAttachment:Destroy()
		gAttachment = nil
	end
	gParticles = {}
	local clone = gTemplate:Clone()
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
			table.insert(gParticles, desc)
		end
	end
	clone.Parent = hrp
	gAttachment = clone
end

local function applyGParticleColors(section)
	local baseColor = SECTION_COLORS[section]
	if not baseColor then return end
	local isUltra = (section == "UltraPrestige")
	for _, emitter in ipairs(gParticles) do
		local color = baseColor
		if isUltra and emitter.Name == "S" then
			color = ULTRA_S_COLOR
		end
		emitter.Color = ColorSequence.new(color)
	end
end

local function setGParticlesEnabled(state)
	for _, emitter in ipairs(gParticles) do
		emitter.Enabled = state
	end
end

local gStandTimer = 0
local gParticlesActive = false
local gActiveSection = nil
local gBurstUntil = 0
local gBurstSection = nil

-- Настройки кнопок
local function findValueObject(startObj, stopFolder, name)
	local node = startObj
	while node do
		local v = node:FindFirstChild(name)
		if v and v:IsA("ValueBase") then return v end
		if node == stopFolder then break end
		node = node.Parent
	end
	return nil
end

local function readSetting(startObj, stopFolder, name, isString)
	local valObj = findValueObject(startObj, stopFolder, name)
	if valObj then
		if isString then return valObj.Value end
		return GameConfig.ParseShorthand(valObj.Value)
	end
	return nil
end

local CachedButtons = {}
local currentButton = nil
local foundCount = 0

local function tryCacheButton(obj)
	if obj.Name ~= "Button" or not obj:IsA("BasePart") then return end
	if CachedButtons[obj] then return end

	local folder = obj.Parent
	while folder and folder ~= workspace do
		if CurrencySet[folder.Name] then break end
		folder = folder.Parent
	end
	if not (folder and CurrencySet[folder.Name]) then return end

	foundCount = foundCount + 1

	local gui = obj:FindFirstChildWhichIsA("BillboardGui")
	local texts = {}
	if gui then
		gui.MaxDistance = 0
		for _, desc in ipairs(gui:GetDescendants()) do
			if desc:IsA("TextLabel") then
				local stroke = desc:FindFirstChildWhichIsA("UIStroke")
				table.insert(texts, {
					Label = desc,
					Stroke = stroke,
					BaseThickness = stroke and stroke.Thickness or 2.5,
				})
			end
		end
	end

	local baseMat = obj.Material
	if baseMat == Enum.Material.Neon then
		baseMat = Enum.Material.SmoothPlastic
	end

	CachedButtons[obj] = {
		Award = folder.Name,
		ForCur = readSetting(obj, folder, "For", true),
		ForVal = readSetting(obj, folder, "ForValue", false) or 0,
		Requires = readSetting(obj, folder, "Requires", false) or 0,
		Gui = gui,
		Texts = texts,
		BaseY = gui and gui.StudsOffset.Y or 0,
		Timer = 0,
		ParticlesOn = false,
		CurrentMat = nil,
		BaseMat = baseMat,
		CanUseCache = false,
	}
end

for _, obj in ipairs(workspace:GetDescendants()) do
	tryCacheButton(obj)
end
workspace.DescendantAdded:Connect(tryCacheButton)
workspace.DescendantRemoving:Connect(function(obj)
	if CachedButtons[obj] then CachedButtons[obj] = nil end
end)
print("[ClientButtons] Найдено кнопок при старте: " .. foundCount)

local function setParticles(button, state)
	local att = button:FindFirstChild("MainA")
	if att then
		for _, child in ipairs(att:GetChildren()) do
			if child.Name == "Main" and child:IsA("ParticleEmitter") then
				child.Enabled = state
			end
		end
	end
end

local function getDistanceToPart(hrp, part)
	if not part or not part:IsA("BasePart") then return math.huge end
	local size = part.Size
	if size.X == 0 or size.Y == 0 or size.Z == 0 then
		return (hrp.Position - part.Position).Magnitude
	end
	local localPoint = part.CFrame:PointToObjectSpace(hrp.Position)
	local clampedPoint = Vector3.new(
		math.clamp(localPoint.X, -size.X / 2, size.X / 2),
		math.clamp(localPoint.Y, -size.Y / 2, size.Y / 2),
		math.clamp(localPoint.Z, -size.Z / 2, size.Z / 2)
	)
	return (localPoint - clampedPoint).Magnitude
end

local lastPurchaseTime = 0
local lastPurchasedButton = nil
local lastTouchedButton = nil
local lastTouchedTime = 0

ButtonEvent.OnClientEvent:Connect(function(action)
	if action == "MegaBought" then
		oneShotSound:Play()
		lastPurchaseTime = os.clock()
		lastPurchasedButton = currentButton
		-- Всплеск частиц престиж-покупки на 1-3 сек
		if currentButton and CachedButtons[currentButton] then
			gBurstSection = CachedButtons[currentButton].Award
			gBurstUntil = os.clock() + (1 + math.random() * 2)
		end
	elseif action == "Bought" then
		lastPurchaseTime = os.clock()
		lastPurchasedButton = currentButton
	end
end)

local FADE_START = 80
local FADE_END = 300
local STROKE_FADE_START = 40
local STROKE_FADE_END = 120
local MIN_THICKNESS = 1

local PRESS_OFFSET_Y = 3
local PRESS_ALPHA = 0.45
local LERP_SPEED = 15

local function easeOutCubic(t)
	return 1 - ((1 - t) ^ 3)
end

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local pData = player:FindFirstChild("PlayerData")
	if not hrp then return end

	-- Клонируем G-аттачмент один раз на каждый спавн (только если он есть)
	if gTemplate and (gAttachment == nil or gAttachment.Parent ~= hrp) then
		setupGAttachment(hrp)
		gParticlesActive = false
		gActiveSection = nil
		gStandTimer = 0
		gBurstUntil = 0
	end

	local camPos = camera.CFrame.Position
	local closestButton = nil
	local closestDist = 4.0

	-- 1) Доступность и поиск ближайшей кнопки
	for btn, data in pairs(CachedButtons) do
		if not btn.Parent then
			CachedButtons[btn] = nil
			continue
		end

		local canUse = true
		local isResettingPrestige = GameConfig.ResetsOnAward[data.Award] ~= nil

		if isResettingPrestige then
			if data.ForCur then
				local reqStat = pData and pData:FindFirstChild(data.ForCur)
				if not (reqStat and reqStat.Value >= data.Requires) then
					canUse = false
				end
			else
				canUse = false
			end
		else
			if data.ForCur and data.ForVal > 0 then
				local stat = pData and pData:FindFirstChild(data.ForCur)
				if stat and stat.Value < data.ForVal then canUse = false end
			elseif data.Requires > 0 then
				local cashVal = pData and pData:FindFirstChild("Cash")
				if not (cashVal and cashVal.Value >= data.Requires) then canUse = false end
			end
		end

		data.CanUseCache = canUse

		local dist = getDistanceToPart(hrp, btn)
		if dist < closestDist and canUse then
			closestButton = btn
			closestDist = dist
		end
	end

	-- 2) Звук
	local targetVol = 0
	if closestButton then
		local isPrestige = GameConfig.ResetsOnAward[CachedButtons[closestButton].Award] ~= nil
		if not isPrestige then
			targetVol = 0.5
		end
	end

	if targetVol > 0 then
		if not loopedSound.IsPlaying then loopedSound:Play() end
		loopedSound.Volume = math.min(targetVol, loopedSound.Volume + dt * 10)
	else
		if loopedSound.IsPlaying then
			loopedSound.Volume = math.max(0, loopedSound.Volume - dt * 15)
			if loopedSound.Volume == 0 then loopedSound:Stop() end
		end
	end

	-- 3) Визуал кнопок
	local now = os.clock()
	local lerpAlpha = 1 - math.exp(-LERP_SPEED * dt)

	for btn, data in pairs(CachedButtons) do
		if not btn.Parent then continue end

		local recentlyBought = (btn == lastPurchasedButton and now - lastPurchaseTime < 0.3)
		local canUse = data.CanUseCache
		local isClosest = (btn == closestButton)

		if isClosest and canUse then
			data.Timer = math.min(1, data.Timer + dt * 10)
		else
			data.Timer = math.max(0, data.Timer - dt * 15)
		end

		local recentlyTouched = (btn == lastTouchedButton and now - lastTouchedTime < 0.5)
		local shouldParticlesBeOn = isClosest or recentlyBought or recentlyTouched
		if data.ParticlesOn ~= shouldParticlesBeOn then
			setParticles(btn, shouldParticlesBeOn)
			data.ParticlesOn = shouldParticlesBeOn
		end

		local targetMat = (canUse or recentlyBought) and Enum.Material.Neon or data.BaseMat
		if data.CurrentMat ~= targetMat then
			btn.Material = targetMat
			data.CurrentMat = targetMat
		end

		if data.Gui then
			local easedProgress = easeOutCubic(data.Timer)
			local targetPressAlpha = easedProgress * PRESS_ALPHA
			local targetOffsetY = data.BaseY + (easedProgress * PRESS_OFFSET_Y)

			local camDist = (camPos - btn.Position).Magnitude
			local fadeAlpha = math.clamp((camDist - FADE_START) / (FADE_END - FADE_START), 0, 1)
			local strokeFadeAlpha = math.clamp((camDist - STROKE_FADE_START) / (STROKE_FADE_END - STROKE_FADE_START), 0, 1)

			local currentY = data.Gui.StudsOffset.Y
			local newY = currentY + (targetOffsetY - currentY) * lerpAlpha
			data.Gui.StudsOffset = Vector3.new(data.Gui.StudsOffset.X, newY, data.Gui.StudsOffset.Z)

			local targetTransparency = math.clamp(fadeAlpha + targetPressAlpha, 0, 1)

			for _, tData in ipairs(data.Texts) do
				local currentTrans = tData.Label.TextTransparency
				tData.Label.TextTransparency = currentTrans + (targetTransparency - currentTrans) * lerpAlpha

				if tData.Stroke then
					local currentStrokeTrans = tData.Stroke.Transparency
					tData.Stroke.Transparency = currentStrokeTrans + (targetTransparency - currentStrokeTrans) * lerpAlpha

					local targetThickness = tData.BaseThickness + (MIN_THICKNESS - tData.BaseThickness) * strokeFadeAlpha
					local currentThick = tData.Stroke.Thickness
					tData.Stroke.Thickness = currentThick + (targetThickness - currentThick) * lerpAlpha
				end
			end
		end
	end

	-- 4) Смена активной кнопки
	if closestButton ~= currentButton then
		if currentButton then
			lastTouchedButton = currentButton
			lastTouchedTime = os.clock()
			ButtonEvent:FireServer("Stop", currentButton)
		end
		if closestButton then
			ButtonEvent:FireServer("Start", closestButton)
		end
		currentButton = closestButton
	end

	-- КАЖДЫЙ КАДР: фактическое состояние подъёма Stats (вне условия смены — больше не «залипает»)
	player:SetAttribute("IsPressing", currentButton ~= nil)

	-- 5) Частицы G-аттачмента
	local nowG = os.clock()
	local desiredOn = false
	local desiredSection = nil

	if nowG < gBurstUntil then
		desiredOn = true
		desiredSection = gBurstSection
	else
		local section = currentButton and CachedButtons[currentButton] and CachedButtons[currentButton].Award
		local isReset = section and (GameConfig.ResetsOnAward[section] ~= nil)
		if section and not isReset then
			gStandTimer = gStandTimer + dt
			if gStandTimer >= 1 then
				desiredOn = true
				desiredSection = section
			end
		else
			gStandTimer = 0
		end
	end

	if desiredOn then
		if not gParticlesActive or gActiveSection ~= desiredSection then
			applyGParticleColors(desiredSection)
			setGParticlesEnabled(true)
			gParticlesActive = true
			gActiveSection = desiredSection
		end
	else
		if gParticlesActive then
			setGParticlesEnabled(false)
			gParticlesActive = false
			gActiveSection = nil
		end
	end
end)