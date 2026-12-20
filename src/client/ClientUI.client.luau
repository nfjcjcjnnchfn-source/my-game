local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local GameConfig = require(ReplicatedStorage.GameConfig)
local guiTemplate = ReplicatedStorage:WaitForChild("Stats")
local ButtonEvent = ReplicatedStorage:WaitForChild("ButtonEvent")

local PRESS_ALPHA = 0.35
local PRESS_OFFSET_Y = 2.5
local PRESS_HOLD = 0.1
local CATCHUP = 0.25

local MAX_DISTANCE = 100
local FADE_START   = 90
local THICK_START  = 5
local THICK_END    = 70
local THICK_MIN    = 1

local playerGuiData = {}
local rebuilding = {}

local function clearPlayerData(plr)
	rebuilding[plr] = nil
	local data = playerGuiData[plr]
	if data then
		if data.gui and data.gui.Parent then
			data.gui:Destroy()
		end
		playerGuiData[plr] = nil
	end
end

local function buildStats(plr, char)
	local head = char:WaitForChild("Head", 10)
	rebuilding[plr] = nil
	if not head then return end
	if plr.Character ~= char or not char.Parent then return end

	local old = playerGuiData[plr]
	if old and old.gui and old.gui.Parent then
		old.gui:Destroy()
	end

	local gui = guiTemplate:Clone()
	gui.Adornee = head
	gui.Enabled = true
	gui.Parent = head

	local labels = {}
	for _, currency in ipairs(GameConfig.Currencies) do
		local label = gui:FindFirstChild(currency, true)
		if label and label:IsA("TextLabel") then
			labels[currency] = { Label = label, LastText = nil, Stat = nil }
			label.Text = currency .. " = Loading..."
		end
	end

	local allTexts = {}
	for _, desc in ipairs(gui:GetDescendants()) do
		if desc:IsA("TextLabel") then
			local stroke = desc:FindFirstChildWhichIsA("UIStroke")
			table.insert(allTexts, {
				Label = desc,
				Stroke = stroke,
				BaseThickness = stroke and stroke.Thickness or THICK_MIN,
			})
		end
	end

	playerGuiData[plr] = {
		gui = gui,
		char = char,
		labels = labels,
		allTexts = allTexts,
		pData = plr:FindFirstChild("PlayerData"),
		displayed = {},
		rate = {},
		snapUntil = {},
		BaseY = gui.StudsOffset.Y,
		PressTimer = 0,
		pressHoldUntil = 0,
	}
end

local function requestBuild(plr, char)
	if not char then return end
	if rebuilding[plr] then return end
	rebuilding[plr] = true
	task.spawn(buildStats, plr, char)
end

local function onPlayerAdded(plr)
	plr.CharacterAdded:Connect(function(char)
		requestBuild(plr, char)
	end)
	if plr.Character then
		requestBuild(plr, plr.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(clearPlayerData)
for _, plr in ipairs(Players:GetPlayers()) do
	onPlayerAdded(plr)
end

ButtonEvent.OnClientEvent:Connect(function(action, targetPlr, currencyList)
	if action ~= "Reset" then return end
	local data = playerGuiData[targetPlr]
	if not data or not currencyList then return end
	local deadline = os.clock() + 0.7
	for _, currency in ipairs(currencyList) do
		data.snapUntil[currency] = deadline
	end
end)

local function easeOutCubic(t)
	return 1 - ((1 - t) ^ 3)
end

RunService.Heartbeat:Connect(function(dt)
	local lerpAlpha = 1 - math.exp(-15 * dt)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position

	for plr, data in pairs(playerGuiData) do
		if not plr.Parent then
			clearPlayerData(plr)
			continue
		end

		local char = plr.Character
		local head = char and char:FindFirstChild("Head")

		if not head or not data.gui or data.gui.Parent ~= head or data.char ~= char then
			if head and char then
				requestBuild(plr, char)
			end
			continue
		end

		local dist = camPos and (camPos - head.Position).Magnitude or 0
		local visible = dist <= MAX_DISTANCE

		-- Визуальные твины считаем только когда игрока видно (оптимизация)
		if visible then
			if plr:GetAttribute("IsPressing") then
				data.pressHoldUntil = now + PRESS_HOLD
			end
			local raised = now < (data.pressHoldUntil or 0)
			if raised then
				data.PressTimer = math.min(1, data.PressTimer + dt * 12)
			else
				data.PressTimer = math.max(0, data.PressTimer - dt * 15)
			end

			local easedProgress = easeOutCubic(data.PressTimer)
			local targetY = data.BaseY + (easedProgress * PRESS_OFFSET_Y)

			local currentY = data.gui.StudsOffset.Y
			local newY = currentY + (targetY - currentY) * lerpAlpha
			data.gui.StudsOffset = Vector3.new(data.gui.StudsOffset.X, newY, data.gui.StudsOffset.Z)

			local pressAlpha = easedProgress * PRESS_ALPHA
			local distFade = math.clamp((dist - FADE_START) / (MAX_DISTANCE - FADE_START), 0, 1)
			local targetAlpha = math.clamp(pressAlpha + distFade, 0, 1)
			local thickT = math.clamp((dist - THICK_START) / (THICK_END - THICK_START), 0, 1)

			for _, tData in ipairs(data.allTexts) do
				local ct = tData.Label.TextTransparency
				tData.Label.TextTransparency = ct + (targetAlpha - ct) * lerpAlpha
				if tData.Stroke then
					local st = tData.Stroke.Transparency
					tData.Stroke.Transparency = st + (targetAlpha - st) * lerpAlpha

					local targetThick = tData.BaseThickness + (THICK_MIN - tData.BaseThickness) * thickT
					local ck = tData.Stroke.Thickness
					tData.Stroke.Thickness = ck + (targetThick - ck) * lerpAlpha
				end
			end
		end

		-- ЗНАЧЕНИЯ: обновляем ВСЕГДА (чтобы при приближении не было "Loading")
		local pData = data.pData
		if not pData or pData.Parent == nil then
			pData = plr:FindFirstChild("PlayerData")
			data.pData = pData
		end
		if not pData then continue end

		for currency, lData in pairs(data.labels) do
			local stat = lData.Stat
			if not stat or stat.Parent == nil then
				stat = pData:FindFirstChild(currency)
				lData.Stat = stat
			end
			if stat then
				local targetVal = stat.Value
				local displayVal = data.displayed[currency]
				local rate = data.rate[currency] or 0

				if displayVal == nil or not visible or now < (data.snapUntil[currency] or 0) then
					-- первый показ / далеко / сброс — мгновенно
					displayVal = targetVal
					rate = 0
				else
					local diff = targetVal - displayVal
					local scale = math.max(math.abs(targetVal), math.abs(displayVal), 1)
					if math.abs(diff) <= scale * 1e-4 then
						displayVal = targetVal
						rate = 0
					else
						local desiredRate = diff / CATCHUP
						rate = rate + (desiredRate - rate) * (1 - math.exp(-12 * dt))
						displayVal = displayVal + rate * dt
						if (diff >= 0 and displayVal > targetVal) or (diff < 0 and displayVal < targetVal) then
							displayVal = targetVal
							rate = 0
						end
					end
				end

				data.displayed[currency] = displayVal
				data.rate[currency] = rate

				local newText = currency .. " = " .. GameConfig.FormatNumber(displayVal)
				if lData.LastText ~= newText then
					lData.Label.Text = newText
					lData.LastText = newText
				end
			end
		end
	end
end)