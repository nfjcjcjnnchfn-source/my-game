local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local StarterGui = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Config = require(RS:WaitForChild("PortalConfig"))
local PortalLogic = require(RS:WaitForChild("PortalLogic"))

local remotes = RS:WaitForChild("PortalRemotes")
local RequestUnlock = remotes:WaitForChild("RequestUnlock")
local RequestTeleport = remotes:WaitForChild("RequestTeleport")
local RequestWorldTeleport = remotes:WaitForChild("RequestWorldTeleport")
local SyncUnlocks = remotes:WaitForChild("SyncUnlocks")

--==================== Настройки ====================--
local DEBUG = false
local MAX_DISTANCE, FADE_START, FADE_END = 70, 65, 69
local BASE_THICKNESS, MIN_THICKNESS = 2, 1
local ENTER_DIST, EXIT_DIST = 30, 33
local OFFSET_Y, RISE_TIME, FALL_TIME = 5, 0.6, 0.3
local PREVIEW_IN, PREVIEW_OUT = 0.15, 0.1
local TP_IN, TP_OUT = 0.15, 0.15
local CHECK_INTERVAL = 0.25
local TP_CLICK_DISTANCE = 26.5
local TP_VISIBLE_THRESHOLD = 0.5
local LOADING_NAME = "Loading"
local LOADING_FADE = 0.3
local CULL_DISTANCE = EXIT_DIST + 30
--===================================================--

local refreshAllButtons -- forward declaration

local unlockedPortals = {}
SyncUnlocks.OnClientEvent:Connect(function(map)
	for id in pairs(map) do unlockedPortals[id] = true end
	if refreshAllButtons then refreshAllButtons() end
end)

local function smooth(t) return t * t * t * (t * (t * 6 - 15) + 10) end
local function moveToward(cur, target, step)
	if cur < target then return math.min(target, cur + step) else return math.max(target, cur - step) end
end

local clickSound = Instance.new("Sound")
clickSound.SoundId = Config.SoundId
clickSound.Volume = 1
clickSound.Parent = SoundService

--============ Loading + скрытие Main/чата/лидерборда ============--
local function propsFor(obj)
	if obj:IsA("TextLabel") then return { "TextTransparency", "BackgroundTransparency", "TextStrokeTransparency" }
	elseif obj:IsA("ImageLabel") then return { "ImageTransparency", "BackgroundTransparency" }
	elseif obj:IsA("Frame") then return { "BackgroundTransparency" }
	elseif obj:IsA("UIStroke") then return { "Transparency" } end
	return nil
end
local origCache = {}
local function cacheOriginals(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		local props = propsFor(d)
		if props and not origCache[d] then
			local t = {}
			for _, p in ipairs(props) do t[p] = d[p] end
			origCache[d] = t
		end
	end
end
local function restoreLoading(gui)
	for _, d in ipairs(gui:GetDescendants()) do
		local o = origCache[d]
		if o then for p, v in pairs(o) do d[p] = v end end
	end
end
local function fadeOutLoading(gui, seconds, onDone)
	local elements = {}
	for _, d in ipairs(gui:GetDescendants()) do
		local o = origCache[d]
		if o then
			local from = {}
			for p in pairs(o) do from[p] = d[p] end
			table.insert(elements, { obj = d, from = from })
		end
	end
	local t = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		t = math.min(seconds, t + dt)
		local a = (seconds > 0) and (t / seconds) or 1
		local eased = 1 - (1 - a) * (1 - a)
		for _, e in ipairs(elements) do
			for p, startV in pairs(e.from) do e.obj[p] = startV + (1 - startV) * eased end
		end
		if t >= seconds then conn:Disconnect(); if onDone then onDone() end end
	end)
end
local function setCoreGuis(enabled)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, enabled) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, enabled) end)
	pcall(function()
		local TCS = game:GetService("TextChatService")
		if TCS.ChatVersion == Enum.ChatVersion.TextChatService then
			local cfg = TCS:FindFirstChildOfClass("ChatWindowConfiguration")
			if cfg then cfg.Enabled = enabled end
		end
	end)
end

task.spawn(function()
	local gui = playerGui:WaitForChild(LOADING_NAME, 10)
	if not gui then warn("[Portals] ScreenGui '" .. LOADING_NAME .. "' не найден")
	else gui.ResetOnSpawn = false; gui.Enabled = false end
end)

local loadingBusy = false
local function showLoading(seconds)
	if loadingBusy then return end
	local gui = playerGui:FindFirstChild(LOADING_NAME)
	if not gui then warn("[Portals] Loading не найден") return end
	loadingBusy = true

	local main = Config.UI and playerGui:FindFirstChild(Config.UI.screenName)
	local mainWas = main and main.Enabled
	if main then main.Enabled = false end

	cacheOriginals(gui); restoreLoading(gui)
	gui.Enabled = true
	setCoreGuis(false)

	task.spawn(function()
		task.wait(math.max(0, seconds - LOADING_FADE))
		fadeOutLoading(gui, LOADING_FADE, function()
			gui.Enabled = false
			restoreLoading(gui)
			setCoreGuis(true)
			if main then main.Enabled = mainWas end
			loadingBusy = false
		end)
	end)
end

--============ UI миров ============--
local worldButtons = {}

local function applyButtonState(entry)
	local w = entry.world
	local b = entry.button
	if w.unlock == nil then
		b.Interactable = true -- всегда открыт: вид НЕ трогаем
		return
	end
	local unlocked = unlockedPortals[w.unlock] == true
	if unlocked then
		b.BackgroundColor3 = Config.UI.unlockedColor
		b.Interactable = true
		if entry.lock then entry.lock.ImageTransparency = 1; entry.lock.Visible = false end
		if entry.label then entry.label.Visible = true end
	else
		b.BackgroundColor3 = Config.UI.lockedColor
		b.Interactable = false
		if entry.lock then entry.lock.ImageTransparency = 0; entry.lock.Visible = true end
		if entry.label then entry.label.Visible = false end
	end
end

refreshAllButtons = function()
	for _, e in ipairs(worldButtons) do applyButtonState(e) end
end

local function pointInPart(pos, part)
	local lp = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size * 0.5
	return math.abs(lp.X) <= h.X and math.abs(lp.Y) <= h.Y and math.abs(lp.Z) <= h.Z
end
local function getCurrentWorldId()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	for _, w in ipairs(Config.Worlds or {}) do
		if w.fPart then
			local fp = workspace:FindFirstChild(w.fPart, true)
			if fp and fp:IsA("BasePart") and pointInPart(hrp.Position, fp) then
				return w.id
			end
		end
	end
	return nil
end

task.spawn(function()
	if not Config.UI then return end
	local main = playerGui:WaitForChild(Config.UI.screenName, 15)
	if not main then warn("[Portals] ScreenGui '" .. Config.UI.screenName .. "' не найден") return end
	main.ResetOnSpawn = false
	local frame = main:WaitForChild(Config.UI.frameName, 10)
	if not frame then warn("[Portals] Frame '" .. Config.UI.frameName .. "' не найден") return end

	for _, w in ipairs(Config.Worlds or {}) do
		local button = frame:FindFirstChild(w.buttonName, true)
		if not button or not button:IsA("GuiButton") then
			warn(("[Portals] Кнопка '%s' не найдена в '%s'"):format(w.buttonName, Config.UI.frameName))
		else
			local lock = w.lockName and (button:FindFirstChild(w.lockName, true) or frame:FindFirstChild(w.lockName, true)) or nil
			if w.lockName and not lock then
				warn(("[Portals] Замок '%s' не найден (кнопка '%s')"):format(w.lockName, w.buttonName))
			end
			local label = button:FindFirstChildWhichIsA("TextLabel", true)
			local entry = { world = w, button = button, lock = lock, label = label }
			table.insert(worldButtons, entry)
			applyButtonState(entry)

			button.Activated:Connect(function()
				local unlocked = (w.unlock == nil) or unlockedPortals[w.unlock]
				if not unlocked then return end
				clickSound:Play()
				local sameWorld = (getCurrentWorldId() == w.id)
				if not sameWorld then
					showLoading(Config.LoadingSeconds)
				end
				RequestWorldTeleport:FireServer(w.id)
			end)
		end
	end
	refreshAllButtons()
	print(("[Portals] UI телепорта готово: кнопок %d"):format(#worldButtons))
end)

--==================== Панели порталов ====================--
local function makePreviewPanel(gui)
	local labels, strokes = {}, {}
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") then table.insert(labels, d) end
		if d:IsA("UIStroke") then table.insert(strokes, d) end
	end
	return {
		gui = gui, fadeIn = PREVIEW_IN, fadeOut = PREVIEW_OUT,
		setAlpha = function(a)
			for _, l in ipairs(labels) do l.TextTransparency = a end
			for _, s in ipairs(strokes) do s.Transparency = a end
		end,
		setThickness = function(t) for _, s in ipairs(strokes) do s.Thickness = t end end,
	}
end
local function makeTpPanel(gui)
	local button = gui:FindFirstChildWhichIsA("ImageButton", true)
	local strokes = {}
	for _, d in ipairs(gui:GetDescendants()) do if d:IsA("UIStroke") then table.insert(strokes, d) end end
	return {
		gui = gui, button = button, fadeIn = TP_IN, fadeOut = TP_OUT,
		setAlpha = function(a)
			if button then button.ImageTransparency = a end
			for _, s in ipairs(strokes) do s.Transparency = a end
		end,
		setThickness = function(t) for _, s in ipairs(strokes) do s.Thickness = t end end,
	}
end

local function portalDistance(ctrl, fromPos)
	local anchor = ctrl.mainGui.Adornee or ctrl.mainGui.Parent
	if not anchor then return math.huge, nil end
	if anchor:IsA("Attachment") then
		local p = anchor.WorldPosition
		return (fromPos - p).Magnitude, p
	elseif anchor:IsA("BasePart") then
		local size = anchor.Size
		local lp = anchor.CFrame:PointToObjectSpace(fromPos)
		local clamped = Vector3.new(
			math.clamp(lp.X, -size.X / 2, size.X / 2),
			math.clamp(lp.Y, -size.Y / 2, size.Y / 2),
			math.clamp(lp.Z, -size.Z / 2, size.Z / 2))
		local world = anchor.CFrame:PointToWorldSpace(clamped)
		return (fromPos - world).Magnitude, anchor.Position
	end
	return math.huge, nil
end

local activeParts = {}
local configByName = {}
for _, cfg in ipairs(Config.Portals) do configByName[cfg.guiPartName] = cfg end

local function computeClickDist(ctrl)
	local usable = (not ctrl.cfg.hasRequirements) or unlockedPortals[ctrl.cfg.id]
	local btn = ctrl.tpPanel.button
	local visible = btn and (btn.ImageTransparency < TP_VISIBLE_THRESHOLD)
	if usable and visible then return TP_CLICK_DISTANCE end
	return 0
end
local function applyClickDist(ctrl, dist)
	if ctrl.clickDetector.MaxActivationDistance ~= dist then ctrl.clickDetector.MaxActivationDistance = dist end
end

local function setupPortal(cfg, part)
	if activeParts[part] then return end
	local d = Config.Defaults
	local needPreview = cfg.hasRequirements
	local mainGui, tpGui, previewGui
	local tries = 0
	repeat
		mainGui = part:FindFirstChild(cfg.mainName or d.mainName, true)
		tpGui = part:FindFirstChild(cfg.tpName or d.tpName, true)
		previewGui = needPreview and part:FindFirstChild(cfg.previewName or d.previewName, true) or nil
		if mainGui and tpGui and (not needPreview or previewGui) then break end
		tries += 1
		task.wait(0.2)
	until tries > 30 or not part.Parent
	if not part.Parent then return end
	if not (mainGui and tpGui and (not needPreview or previewGui)) then
		warn(("[Portals] ❌ У '%s' не хватает GUI"):format(cfg.guiPartName)); return
	end

	tpGui.AlwaysOnTop = true
	local tpPanel = makeTpPanel(tpGui)
	if tpPanel.button then
		tpPanel.button.ImageTransparency = 1
		task.spawn(function() pcall(function() ContentProvider:PreloadAsync({ tpPanel.button }) end) end)
	end

	local mainLabel = mainGui:FindFirstChildWhichIsA("TextLabel")
	local mainStroke = mainLabel and mainLabel:FindFirstChildWhichIsA("UIStroke")

	local function doTeleport()
		clickSound:Play()
		showLoading(Config.LoadingSeconds)
		RequestTeleport:FireServer(cfg.id)
	end

	local clickDetector = part:FindFirstChildWhichIsA("ClickDetector")
	if not clickDetector then clickDetector = Instance.new("ClickDetector"); clickDetector.Parent = part end
	clickDetector.MaxActivationDistance = 0
	clickDetector.MouseClick:Connect(function(clicker)
		if clicker ~= player then return end
		local usable = (not cfg.hasRequirements) or unlockedPortals[cfg.id]
		local btn = tpPanel.button
		local visible = btn and (btn.ImageTransparency < TP_VISIBLE_THRESHOLD)
		if usable and visible then doTeleport() end
	end)

	local ctrl = {
		cfg = cfg, part = part, mainGui = mainGui, mainLabel = mainLabel, mainStroke = mainStroke,
		previewPanel = previewGui and makePreviewPanel(previewGui) or nil,
		tpPanel = tpPanel, preview = previewGui, clickDetector = clickDetector,
		state = "down", offsetT = 0, activePanel = nil, panelVis = 0,
		checkTimer = 0, unlockRequested = false, base = mainGui.StudsOffset,
	}
	tpGui.Enabled = false
	if previewGui then previewGui.Enabled = false end
	activeParts[part] = ctrl
	print(("[Portals] ✅ Портал '%s' настроен"):format(cfg.id))
end

local function tryPart(inst)
	local cfg = configByName[inst.Name]
	if cfg and (inst:IsA("BasePart") or inst:IsA("Model")) and not activeParts[inst] then
		task.spawn(function()
			local ok, err = pcall(setupPortal, cfg, inst)
			if not ok then warn(("[Portals] Ошибка '%s': %s"):format(cfg.id, tostring(err))) end
		end)
	end
end
for _, inst in ipairs(workspace:GetDescendants()) do tryPart(inst) end
workspace.DescendantAdded:Connect(tryPart)

local function desiredPanel(ctrl)
	if not ctrl.cfg.hasRequirements then return ctrl.tpPanel end
	if unlockedPortals[ctrl.cfg.id] then return ctrl.tpPanel end
	return ctrl.previewPanel
end

local function updatePortal(ctrl, dt)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	local charDist, center
	if hrp then charDist, center = portalDistance(ctrl, hrp.Position)
	else local _, c = portalDistance(ctrl, Vector3.new()); center = c; charDist = math.huge end
	if not center then return end

	local cam = workspace.CurrentCamera
	local camDist = cam and (cam.CFrame.Position - center).Magnitude or math.huge

	if ctrl.state == "down" and not ctrl.activePanel and charDist > CULL_DISTANCE and camDist > MAX_DISTANCE then
		applyClickDist(ctrl, 0)
		return
	end

	if camDist <= MAX_DISTANCE and ctrl.mainLabel then
		local fade = math.clamp((camDist - FADE_START) / (FADE_END - FADE_START), 0, 1)
		ctrl.mainLabel.TextTransparency = fade
		if ctrl.mainStroke then ctrl.mainStroke.Transparency = fade end
	end
	local thickAlpha = math.clamp(camDist / MAX_DISTANCE, 0, 1)
	local thickness = BASE_THICKNESS + (MIN_THICKNESS - BASE_THICKNESS) * thickAlpha
	if ctrl.mainStroke then ctrl.mainStroke.Thickness = thickness end

	if ctrl.cfg.hasRequirements and not unlockedPortals[ctrl.cfg.id] then
		ctrl.checkTimer -= dt
		if ctrl.checkTimer <= 0 then
			ctrl.checkTimer = CHECK_INTERVAL
			local met, report = PortalLogic.meets(player, ctrl.preview, Config.StatsFolderName)
			if DEBUG and charDist < 70 then print(report) end
			if met then
				unlockedPortals[ctrl.cfg.id] = true
				if refreshAllButtons then refreshAllButtons() end
				if not ctrl.unlockRequested then
					ctrl.unlockRequested = true
					RequestUnlock:FireServer(ctrl.cfg.id)
					print(("[Portals] '%s' — требования выполнены"):format(ctrl.cfg.id))
				end
			end
		end
	end

	local wantUp, wantDown = charDist < ENTER_DIST, charDist > EXIT_DIST
	if ctrl.state == "down" then
		if wantUp then ctrl.state = "rising" end
	elseif ctrl.state == "rising" then
		if wantDown then ctrl.state = "falling"
		else ctrl.offsetT = math.min(1, ctrl.offsetT + dt / RISE_TIME); if ctrl.offsetT >= 1 then ctrl.state = "up" end end
	elseif ctrl.state == "up" then
		if wantDown then ctrl.state = "hiding" end
	elseif ctrl.state == "hiding" then
		if wantUp then ctrl.state = "up" elseif ctrl.panelVis <= 0 then ctrl.state = "falling" end
	elseif ctrl.state == "falling" then
		if wantUp then ctrl.state = "rising"
		else ctrl.offsetT = math.max(0, ctrl.offsetT - dt / FALL_TIME); if ctrl.offsetT <= 0 then ctrl.state = "down" end end
	end

	ctrl.mainGui.StudsOffset = ctrl.base:Lerp(ctrl.base + Vector3.new(0, OFFSET_Y, 0), smooth(ctrl.offsetT))

	local want = desiredPanel(ctrl)
	if ctrl.state == "up" then
		if ctrl.activePanel == nil then
			ctrl.activePanel = want; ctrl.panelVis = 0
			ctrl.activePanel.gui.Enabled = true; ctrl.activePanel.setAlpha(1)
		elseif ctrl.activePanel ~= want then
			ctrl.panelVis = moveToward(ctrl.panelVis, 0, dt / ctrl.activePanel.fadeOut)
			ctrl.activePanel.setAlpha(1 - ctrl.panelVis)
			if ctrl.panelVis <= 0 then
				ctrl.activePanel.gui.Enabled = false
				ctrl.activePanel = want; ctrl.activePanel.gui.Enabled = true; ctrl.activePanel.setAlpha(1)
			end
		else
			ctrl.panelVis = moveToward(ctrl.panelVis, 1, dt / ctrl.activePanel.fadeIn)
			ctrl.activePanel.setAlpha(1 - ctrl.panelVis)
			ctrl.activePanel.setThickness(thickness)
		end
	elseif ctrl.activePanel then
		ctrl.panelVis = moveToward(ctrl.panelVis, 0, dt / ctrl.activePanel.fadeOut)
		ctrl.activePanel.setAlpha(1 - ctrl.panelVis)
		if ctrl.panelVis <= 0 then ctrl.activePanel.gui.Enabled = false; ctrl.activePanel = nil end
	end

	applyClickDist(ctrl, computeClickDist(ctrl))
end

RunService.RenderStepped:Connect(function(dt)
	for part, ctrl in pairs(activeParts) do
		if part.Parent then updatePortal(ctrl, dt) else activeParts[part] = nil end
	end
end)