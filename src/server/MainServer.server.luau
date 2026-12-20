local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local ButtonEvent = ReplicatedStorage:WaitForChild("ButtonEvent")

--=================== НАСТРОЙКИ ===================--
local CD = 0.15                     -- частота начисления, сек
local TOUCH_DISTANCE = 4.0          -- макс. дистанция до кнопки (по поверхности), студы
local ADMIN_NAME = "4rwzk"          -- кому доступны /off /on

-- геймпасс-множители (перемножаются, если куплены оба)
local GAMEPASS_MULTIPLIERS = {
	[1898474288] = 2, -- x2 ко всем заработкам
	[1899980196] = 5, -- x5 ко всем заработкам
}

-- grace-начисление за быстрое касание
local GRACE_FRACTION = 0.5  -- суммарно половина от Earn
local GRACE_TICKS    = 2    -- «пару раз»
local GRACE_CD       = 0.4  -- кулдаун на одну кнопку, сек
--=================================================--

--=================== СОСТОЯНИЕ ===================--
local CachedButtons = {}        -- [BasePart] = config
local ActiveButtons = {}        -- [player] = { [btn] = true }
local LastProcessTime = {}      -- [player] = os.clock()
local OwnedPasses = {}          -- [player] = { [passId] = true }
local GamepassMult = {}         -- [player] = number
local MultiplierDisabled = {}   -- [player] = true (только для 4rwzk)
local graceCooldown = {}        -- [player] = { [btn] = os.clock() }

local currencyLookup = {}
for _, c in ipairs(GameConfig.Currencies) do
	currencyLookup[c] = true
end
--=================================================--

--=================== ЧТЕНИЕ НАСТРОЕК КНОПОК ===================--
local function findValueObject(startObj, stopFolder, name)
	local obj = startObj
	while obj do
		local found = obj:FindFirstChild(name)
		if found and found:IsA("ValueBase") then
			return found
		end
		if obj == stopFolder then break end
		obj = obj.Parent
	end
	return nil
end

local function readSetting(startObj, stopFolder, name, isString)
	local vo = findValueObject(startObj, stopFolder, name)
	if not vo then
		return isString and "" or 0
	end
	local val = vo.Value
	if isString then
		return tostring(val)
	end
	if type(val) == "string" then
		return GameConfig.ParseShorthand(val)
	end
	return val
end

local function findCurrencyFolder(btn)
	local obj = btn.Parent
	while obj and obj ~= workspace do
		if currencyLookup[obj.Name] then
			return obj
		end
		obj = obj.Parent
	end
	return nil
end

local function buildConfig(btn)
	local curFolder = findCurrencyFolder(btn)
	if not curFolder then return nil end

	-- ВАЖНО: имена объектов настроек как в ClientButtons: For / ForValue / Requires / Earn
	local forCur = readSetting(btn, curFolder, "For", true)
	return {
		Award = curFolder.Name,
		Earn = readSetting(btn, curFolder, "Earn", false),
		ForCur = (forCur ~= "" and forCur) or nil,
		ForVal = readSetting(btn, curFolder, "ForValue", false),
		Requires = readSetting(btn, curFolder, "Requires", false),
	}
end

local function cacheButton(inst)
	if inst:IsA("BasePart") and inst.Name == "Button" then
		local config = buildConfig(inst)
		if config then
			CachedButtons[inst] = config
		end
	end
end

for _, desc in ipairs(workspace:GetDescendants()) do
	cacheButton(desc)
end
workspace.DescendantAdded:Connect(cacheButton)
workspace.DescendantRemoving:Connect(function(inst)
	CachedButtons[inst] = nil
end)
--=============================================================--

-- дистанция по поверхности кнопки (совпадает с клиентом)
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

--=================== ГЕЙМПАСС-МНОЖИТЕЛИ ===================--
local function recomputeGamepassMult(player)
	local mult = 1
	local owned = OwnedPasses[player]
	if owned then
		for passId, value in pairs(GAMEPASS_MULTIPLIERS) do
			if owned[passId] then
				mult = mult * value
			end
		end
	end
	GamepassMult[player] = mult
end

local function markPassOwned(player, passId)
	OwnedPasses[player] = OwnedPasses[player] or {}
	OwnedPasses[player][passId] = true
	player:SetAttribute("HasGamepass_" .. passId, true)
	recomputeGamepassMult(player)
end

local function setupGamepasses(player)
	OwnedPasses[player] = {}
	GamepassMult[player] = 1
	for passId in pairs(GAMEPASS_MULTIPLIERS) do
		task.spawn(function()
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			if ok and owns then
				markPassOwned(player, passId)
			end
		end)
	end
end

local function getGamepassMult(player)
	if MultiplierDisabled[player] then return 1 end
	return GamepassMult[player] or 1
end
--=========================================================--

--=================== GRACE-НАЧИСЛЕНИЕ ===================--
local function giveGraceAward(player, btn)
	local config = CachedButtons[btn]
	if not config then return end
	-- только обычные кнопки заработка (без сброса и без требований/стоимости)
	if GameConfig.ResetsOnAward[config.Award] then return end
	if config.ForCur and config.ForVal > 0 then return end
	if config.Requires and config.Requires > 0 then return end

	local data = player:FindFirstChild("PlayerData")
	if not data then return end
	local awardStat = data:FindFirstChild(config.Award)
	if not awardStat then return end

	local playerDataTbl = {}
	for _, v in ipairs(data:GetChildren()) do
		playerDataTbl[v.Name] = v.Value
	end
	local mult = GameConfig.GetMultiplier(config.Award, playerDataTbl)
	local gpMult = getGamepassMult(player)
	local perTick = config.Earn * (GRACE_FRACTION / GRACE_TICKS) * mult * gpMult

	for _ = 1, GRACE_TICKS do
		awardStat.Value = awardStat.Value + perTick
		task.wait(0.05)
	end
end
--=======================================================--

--=================== ОБРАБОТКА КНОПКИ ===================--
local function processButton(player, btn)
	local now = os.clock()
	if now - (LastProcessTime[player] or 0) < CD then return end

	local config = CachedButtons[btn]
	if not config then return end

	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if getDistanceToPart(hrp, btn) > TOUCH_DISTANCE then return end

	local data = player:FindFirstChild("PlayerData")
	if not data then return end

	LastProcessTime[player] = now

	local playerDataTbl = {}
	for _, v in ipairs(data:GetChildren()) do
		playerDataTbl[v.Name] = v.Value
	end

	local gpMult = getGamepassMult(player) -- /off глушит только геймпасс, престиж-бусты остаются
	local resetList = GameConfig.ResetsOnAward[config.Award]

	if resetList ~= nil then
		----- ПРЕСТИЖ-КНОПКА (сброс) -----
		if not config.ForCur then return end
		local reqStat = data:FindFirstChild(config.ForCur)
		if not (reqStat and reqStat.Value >= config.Requires) then return end

		local mult = GameConfig.GetMultiplier(config.Award, playerDataTbl)
		local finalEarn = config.Earn * mult * gpMult

		local awardStat = data:FindFirstChild(config.Award)
		if awardStat then
			awardStat.Value = awardStat.Value + finalEarn
		end

		for _, curToReset in ipairs(resetList) do
			local statToReset = data:FindFirstChild(curToReset)
			if statToReset then
				statToReset.Value = 0
			end
		end

		ButtonEvent:FireClient(player, "MegaBought")
		ButtonEvent:FireAllClients("Reset", player, resetList)
	else
		----- ОБЫЧНАЯ КНОПКА -----
		if config.ForCur and config.ForVal > 0 then
			local reqStat = data:FindFirstChild(config.ForCur)
			if reqStat and reqStat.Value >= config.ForVal then
				reqStat.Value = reqStat.Value - config.ForVal
			else
				return
			end
		elseif config.Requires > 0 then
			local cashVal = data:FindFirstChild("Cash")
			if not (cashVal and cashVal.Value >= config.Requires) then
				return
			end
		end

		local mult = GameConfig.GetMultiplier(config.Award, playerDataTbl)
		local finalEarn = config.Earn * mult * gpMult

		local awardStat = data:FindFirstChild(config.Award)
		if awardStat then
			awardStat.Value = awardStat.Value + finalEarn
		end

		if config.ForCur then
			ButtonEvent:FireClient(player, "Bought")
		end
	end
end
--=======================================================--

--=================== ПРИЁМ СОБЫТИЙ ОТ КЛИЕНТА ===================--
ButtonEvent.OnServerEvent:Connect(function(player, action, btn)
	if typeof(btn) ~= "Instance" or not btn:IsA("BasePart") then return end
	if not CachedButtons[btn] then return end

	if action == "Start" then
		-- grace за быстрое касание
		local now = os.clock()
		graceCooldown[player] = graceCooldown[player] or {}
		if now - (graceCooldown[player][btn] or 0) >= GRACE_CD then
			graceCooldown[player][btn] = now
			task.spawn(function()
				giveGraceAward(player, btn)
			end)
		end

		ActiveButtons[player] = ActiveButtons[player] or {}
		ActiveButtons[player][btn] = true
		processButton(player, btn) -- мгновенное первое начисление/сброс, без ожидания тика
	elseif action == "Stop" then
		if ActiveButtons[player] then
			ActiveButtons[player][btn] = nil
		end
	end
end)

-- главный цикл начисления
task.spawn(function()
	while true do
		task.wait(CD)
		for player, btns in pairs(ActiveButtons) do
			if player.Parent then
				for btn in pairs(btns) do
					processButton(player, btn)
				end
			end
		end
	end
end)
--===============================================================--

--=================== ИГРОКИ ===================--
local function onPlayerAdded(player)
	setupGamepasses(player)

	player.Chatted:Connect(function(message)
		if player.Name ~= ADMIN_NAME then return end
		local cmd = string.lower((string.gsub(message, "%s+", "")))
		if cmd == "/off" then
			MultiplierDisabled[player] = true
		elseif cmd == "/on" then
			MultiplierDisabled[player] = nil
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player)
	ActiveButtons[player] = nil
	LastProcessTime[player] = nil
	OwnedPasses[player] = nil
	GamepassMult[player] = nil
	MultiplierDisabled[player] = nil
	graceCooldown[player] = nil
end)

-- мгновенная смена множителя при покупке в игре
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if not wasPurchased then return end
	if GAMEPASS_MULTIPLIERS[passId] then
		markPassOwned(player, passId)
	end
end)
--==============================================--