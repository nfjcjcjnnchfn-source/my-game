local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = DataStoreService:GetDataStore("PlayerData_V2")
local GameConfig = require(ReplicatedStorage.GameConfig)
local ButtonEvent = ReplicatedStorage:WaitForChild("ButtonEvent")

print("[DataManager] Скрипт успешно запущен на сервере!")

local DataLoaded = {}

-- Загрузка с ретраями. Возвращает (data, ok):
--   ok = true  -> GetAsync успешно (в т.ч. новый игрок с пустыми данными)
--   ok = false -> все попытки провалились (данные НЕ трогаем/не сохраняем)
local function getDataAsync(player)
	local key = "UID_" .. player.UserId
	local result
	local ok = false

	for attempt = 1, 5 do
		local success, res = pcall(function()
			return PlayerData:GetAsync(key)
		end)
		if success then
			ok = true
			result = res
			break
		else
			warn("[DataManager] Ошибка загрузки для " .. player.Name
				.. " (попытка " .. attempt .. "): " .. tostring(res))
			task.wait(1.5)
		end
	end

	local data = {}
	if ok and type(result) == "table" then
		data = result
	end
	for _, currency in ipairs(GameConfig.Currencies) do
		if data[currency] == nil then
			data[currency] = GameConfig.StartingValues[currency] or 0
		end
	end
	return data, ok
end

local function saveData(player)
	if not DataLoaded[player] then return end -- не сохраняем, если данные не загрузились корректно
	local pData = player:FindFirstChild("PlayerData")
	if not pData then return end

	local data = {}
	for _, val in ipairs(pData:GetChildren()) do
		if val:IsA("ValueBase") then
			data[val.Name] = val.Value
		end
	end

	local key = "UID_" .. player.UserId
	for i = 1, 3 do
		local success, err = pcall(function()
			PlayerData:UpdateAsync(key, function(oldData)
				return data
			end)
		end)
		if success then break end
		warn("Save failed for " .. player.Name .. ": " .. tostring(err) .. ". Retrying...")
		task.wait(2)
	end
end

local function grantCurrency(player, amount, currency)
	local pData = player:FindFirstChild("PlayerData")
	if not pData then return end
	local stat = pData:FindFirstChild(currency)
	if stat then
		stat.Value = stat.Value + amount
	end
end

-- Мгновенный сброс всех статов + сигнал клиентам на моментальное отображение
local function resetPlayer(player)
	local pData = player:FindFirstChild("PlayerData")
	if not pData then return end
	for _, currency in ipairs(GameConfig.Currencies) do
		local stat = pData:FindFirstChild(currency)
		if stat then
			stat.Value = GameConfig.StartingValues[currency] or 0
		end
	end
	ButtonEvent:FireAllClients("Reset", player, GameConfig.Currencies)
end

pcall(function()
	MessagingService:SubscribeAsync("GlobalGiveCurrency", function(message)
		local data = message.Data
		for _, plr in ipairs(Players:GetPlayers()) do
			grantCurrency(plr, data.Amount, data.Currency)
		end
	end)
end)

local function onPlayerAdded(player)
	if player:FindFirstChild("PlayerData") then return end

	print("[DataManager] Игрок зашел: " .. player.Name)

	-- 1) Мгновенно создаём папку + значения (реплицируется всем клиентам сразу)
	local pDataFolder = Instance.new("Folder")
	pDataFolder.Name = "PlayerData"

	for _, currency in ipairs(GameConfig.Currencies) do
		local val = Instance.new("NumberValue")
		val.Name = currency
		val.Value = GameConfig.StartingValues[currency] or 0
		val.Parent = pDataFolder
	end
	pDataFolder.Parent = player

	print("[DataManager] Папка PlayerData СОЗДАНА для " .. player.Name)

	-- 2) Подгружаем из DataStore и накатываем поверх (с ретраями и защитой от потери)
	task.spawn(function()
		local data, ok = getDataAsync(player)
		if not player.Parent then return end
		for _, currency in ipairs(GameConfig.Currencies) do
			local stat = pDataFolder:FindFirstChild(currency)
			if stat then
				stat.Value = data[currency] or 0
			end
		end
		if ok then
			DataLoaded[player] = true
			print("[DataManager] Данные загружены из DataStore для " .. player.Name)
		else
			warn("[DataManager] НЕ удалось загрузить данные для " .. player.Name
				.. " — сохранение отключено, чтобы не перезаписать прогресс нулями.")
		end
	end)

	player.Chatted:Connect(function(message)
		if player.Name ~= "4rwzk" then return end
		local args = string.split(message, " ")

		if args[1] == "/give" then
			local targetStr, amountStr, currencyStr = args[2], args[3], args[4]
			if not targetStr or not amountStr or not currencyStr then return end
			if not table.find(GameConfig.Currencies, currencyStr) then return end

			local amount = GameConfig.ParseShorthand(amountStr)
			local targetLower = string.lower(targetStr)

			if targetLower == "all" then
				for _, plr in ipairs(Players:GetPlayers()) do grantCurrency(plr, amount, currencyStr) end
				print("Выдано " .. amountStr .. " " .. currencyStr .. " всем на сервере.")
			elseif targetLower == "allgame" then
				for _, plr in ipairs(Players:GetPlayers()) do grantCurrency(plr, amount, currencyStr) end
				pcall(function()
					MessagingService:PublishAsync("GlobalGiveCurrency", { Amount = amount, Currency = currencyStr })
				end)
				print("Выдано " .. amountStr .. " " .. currencyStr .. " всем в игре.")
			else
				local targetPlr = Players:FindFirstChild(targetStr)
				if targetPlr then
					grantCurrency(targetPlr, amount, currencyStr)
					print("Выдано " .. amountStr .. " " .. currencyStr .. " игроку " .. targetPlr.Name .. ".")
				end
			end

		elseif args[1] == "/res" then
			local targetStr = args[2]
			if targetStr and string.lower(targetStr) == "all" then
				for _, plr in ipairs(Players:GetPlayers()) do resetPlayer(plr) end
				print("Статы сброшены всем на сервере.")
			elseif targetStr then
				local targetPlr = Players:FindFirstChild(targetStr)
				if targetPlr then
					resetPlayer(targetPlr)
					print("Статы сброшены игроку " .. targetPlr.Name .. ".")
				end
			else
				resetPlayer(player)
				print("Статы сброшены для " .. player.Name .. ".")
			end
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	saveData(player)
	DataLoaded[player] = nil
end)

task.spawn(function()
	while task.wait(120) do
		for _, player in ipairs(Players:GetPlayers()) do
			saveData(player)
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(saveData, player)
	end
	task.wait(3)
end)