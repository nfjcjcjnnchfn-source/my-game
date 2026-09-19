local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local OPEN_TIME = 0.45 -- сделали плавнее
local CLOSE_TIME = 0.6
local CLOSE_DELAY = 1 -- теперь 1 секунда

local hitsRoot = workspace:WaitForChild("Hits")

-- =========================
-- Проверка Keycard
-- =========================
local function hasKeycard(player)
	if not player then return false end

	local char = player.Character
	if not char then return false end

	if char:FindFirstChild("Keycard") then return true end

	local backpack = player:FindFirstChild("Backpack")
	if backpack and backpack:FindFirstChild("Keycard") then
		return true
	end

	return false
end

local function getPlayerFromPart(part)
	local character = part.Parent
	if not character then return nil end
	return Players:GetPlayerFromCharacter(character)
end

-- =========================
-- Система двери
-- =========================
local function setupDoor(doorModel, hitsFolder)

	local hit1 = hitsFolder:FindFirstChild("Hit1Part")
	local hit2 = hitsFolder:FindFirstChild("Hit2Part")
	if not hit1 or not hit2 then return end

	local colorPart = doorModel:FindFirstChild("ColorPart")
	local successSound = colorPart and colorPart:FindFirstChild("Success")
	local cancelSound = colorPart and colorPart:FindFirstChild("Cancel")

	-- состояние
	local touchingPlayers = {}
	local state = "closed" -- closed / opening / open / closing

	local closeTimer = nil
	local currentTweenId = 0

	local baseColor = colorPart and colorPart.Color

	-- =========================
	-- Коллизии
	-- =========================
	local function setCollision(enabled)
		for _, obj in ipairs(doorModel:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.CanCollide = enabled
			end
		end
	end

	-- =========================
	-- Цвет
	-- =========================
	local function tweenColor(color, time)
		if not colorPart then return end

		local tween = TweenService:Create(
			colorPart,
			TweenInfo.new(time),
			{Color = color}
		)
		tween:Play()
	end

	-- =========================
	-- Вращение
	-- =========================
	local function rotate(x, y, z, time, newState)
		currentTweenId += 1
		local thisTween = currentTweenId

		state = newState

		local startCF = doorModel:GetPivot()
		local position = startCF.Position

		local targetCF = CFrame.new(position) * CFrame.Angles(
			math.rad(x),
			math.rad(y),
			math.rad(z)
		)

		local startTime = tick()

		while true do
			if thisTween ~= currentTweenId then return end

			local alpha = (tick() - startTime) / time

			if alpha >= 1 then
				doorModel:PivotTo(targetCF)
				break
			end

			local smooth = math.sin(alpha * math.pi * 0.5) -- плавнее

			local newCF = startCF:Lerp(targetCF, smooth)
			doorModel:PivotTo(newCF)

			RunService.Heartbeat:Wait()
		end

		if newState == "open" then
			state = "open"
		elseif newState == "closed" then
			state = "closed"
			setCollision(true)

			if colorPart then
				tweenColor(baseColor, 0.1)
			end
		end
	end

	-- =========================
	-- Закрытие
	-- =========================
	local function startClose()
		if closeTimer then return end

		closeTimer = task.delay(CLOSE_DELAY, function()
			closeTimer = nil

			if next(touchingPlayers) == nil and state == "open" then
				state = "closing"
				rotate(0, 0, 90, CLOSE_TIME, "closed")
			end
		end)
	end

	local function cancelClose()
		if closeTimer then
			task.cancel(closeTimer)
			closeTimer = nil
		end
	end

	-- =========================
	-- УСПЕШНОЕ открытие
	-- =========================
	local function successOpen(side)
		if state == "open" then return end

		cancelClose()
		setCollision(false)

		tweenColor(Color3.fromRGB(68,226,57), 0.1)

		if successSound then
			successSound:Play()
		end

		state = "opening"

		if side == 1 then
			rotate(0, -75, 90, OPEN_TIME, "open")
		else
			rotate(0, 75, 90, OPEN_TIME, "open")
		end
	end

	-- =========================
	-- ОШИБКА (нет карты)
	-- =========================
	local cancelCooldown = false

	local function denyEffect()
		if cancelCooldown then return end
		cancelCooldown = true

		if colorPart then
			colorPart.Color = Color3.fromRGB(0,0,0)

			if cancelSound then
				cancelSound:Play()
			end

			task.delay(0.1, function()
				if colorPart then
					colorPart.Color = baseColor
				end
				cancelCooldown = false
			end)
		end
	end

	-- =========================
	-- Touch
	-- =========================
	local function onTouch(hit, side)
		local player = getPlayerFromPart(hit)
		if not player then return end

		if hasKeycard(player) then
			touchingPlayers[player] = true
			successOpen(side)
		else
			denyEffect()
		end
	end

	local function onTouchEnded(hit)
		local player = getPlayerFromPart(hit)
		if not player then return end

		touchingPlayers[player] = nil

		if next(touchingPlayers) == nil then
			startClose()
		end
	end

	hit1.Touched:Connect(function(hit)
		onTouch(hit, 1)
	end)

	hit2.Touched:Connect(function(hit)
		onTouch(hit, 2)
	end)

	hit1.TouchEnded:Connect(onTouchEnded)
	hit2.TouchEnded:Connect(onTouchEnded)
end

-- =========================
-- Инициализация
-- =========================
for _, folder in ipairs(hitsRoot:GetChildren()) do
	local door = workspace:FindFirstChild(folder.Name)
	if door then
		setupDoor(door, folder)
	end
end

hitsRoot.ChildAdded:Connect(function(folder)
	task.wait(0.1)
	local door = workspace:FindFirstChild(folder.Name)
	if door then
		setupDoor(door, folder)
	end
end)