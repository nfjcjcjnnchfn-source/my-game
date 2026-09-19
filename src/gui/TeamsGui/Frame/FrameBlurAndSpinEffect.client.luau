local frame = script.Parent
local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local ContextActionService = game:GetService("ContextActionService")

-- 🎯 ТОЧКА КАМЕРЫ
local cameraPart = workspace:WaitForChild("CameraPoint")

-- 🔒 Флаг: играло ли интро
local introPlayedFlag = player:FindFirstChild("IntroPlayed")
if not introPlayedFlag then
	introPlayedFlag = Instance.new("BoolValue")
	introPlayedFlag.Name = "IntroPlayed"
	introPlayedFlag.Value = false
	introPlayedFlag.Parent = player
end

-- Переменные
local blurEffect
local musicSound
local spinThread
local characterAddedConn

local originalMaxZoom = player.CameraMaxZoomDistance
local originalMinZoom = player.CameraMinZoomDistance

local effectActive = false

-- НАСТРОЙКИ КАМЕРЫ
local ORBIT_RADIUS = 12
local ORBIT_HEIGHT = 3
local ORBIT_DURATION = 10

-- ─────────────────────────
-- БЛОК ВВОДА
-- ─────────────────────────
local function sinkInput()
	return Enum.ContextActionResult.Sink
end

local function blockCameraInput()
	ContextActionService:BindAction(
		"BlockCamera",
		sinkInput,
		false,
		Enum.UserInputType.MouseMovement,
		Enum.UserInputType.MouseWheel,
		Enum.UserInputType.Touch
	)

	player.CameraMaxZoomDistance = ORBIT_RADIUS
	player.CameraMinZoomDistance = ORBIT_RADIUS
end

local function unblockCameraInput()
	ContextActionService:UnbindAction("BlockCamera")
	player.CameraMaxZoomDistance = originalMaxZoom
	player.CameraMinZoomDistance = originalMinZoom
end

-- ─────────────────────────
-- ДВИЖЕНИЕ
-- ─────────────────────────
local function blockMovement()
	local char = player.Character or player.CharacterAdded:Wait()
	local hum = char:WaitForChild("Humanoid")

	hum.WalkSpeed = 0
	hum.JumpPower = 0
end

local function restoreMovement()
	local char = player.Character
	if not char then return end

	local hum = char:FindFirstChild("Humanoid")
	if hum then
		hum.WalkSpeed = 16
		hum.JumpPower = 50
	end
end

-- ─────────────────────────
-- BLUR
-- ─────────────────────────
local function addBlur()
	blurEffect = Instance.new("BlurEffect")
	blurEffect.Size = 18
	blurEffect.Parent = camera
end

local function removeBlur()
	if blurEffect then
		blurEffect:Destroy()
		blurEffect = nil
	end
end

-- ─────────────────────────
-- МУЗЫКА (ТОЛЬКО 1 РАЗ)
-- ─────────────────────────
local function playMusic()
	if introPlayedFlag.Value then return end

	musicSound = Instance.new("Sound")
	musicSound.SoundId = "rbxassetid://116693504540343"
	musicSound.Looped = true
	musicSound.Volume = 0.5
	musicSound.Parent = camera
	musicSound:Play()

	introPlayedFlag.Value = true
end

local function stopMusic()
	if musicSound then
		musicSound:Destroy()
		musicSound = nil
	end
end

-- ─────────────────────────
-- СБРОС КАМЕРЫ (ФИКС)
-- ─────────────────────────
local function resetCamera()
	local char = player.Character or player.CharacterAdded:Wait()
	local hum = char:WaitForChild("Humanoid")

	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = hum
end

-- ─────────────────────────
-- ВРАЩЕНИЕ КАМЕРЫ ВОКРУГ ДЕТАЛИ
-- ─────────────────────────
local function spinCamera()
	camera.CameraType = Enum.CameraType.Scriptable

	local angle = 0

	while frame.Visible do
		local center = cameraPart.Position + Vector3.new(0, ORBIT_HEIGHT, 0)

		local camPos = center + Vector3.new(
			math.cos(angle) * ORBIT_RADIUS,
			0,
			math.sin(angle) * ORBIT_RADIUS
		)

		camera.CFrame = CFrame.lookAt(
			camPos,
			cameraPart.Position + Vector3.new(0, 2, 0)
		)

		angle += (2 * math.pi) / (ORBIT_DURATION * 60)
		task.wait(1/60)
	end

	resetCamera()
end

-- ─────────────────────────
-- АКТИВАЦИЯ
-- ─────────────────────────
local function activate()
	if effectActive then return end
	effectActive = true

	addBlur()
	blockMovement()
	blockCameraInput()
	playMusic()

	if spinThread then task.cancel(spinThread) end
	spinThread = task.spawn(spinCamera)

	if characterAddedConn then characterAddedConn:Disconnect() end
	characterAddedConn = player.CharacterAdded:Connect(function()
		if frame.Visible then
			task.wait(0.1)
			blockMovement()
		else
			resetCamera()
		end
	end)
end

-- ─────────────────────────
-- ДЕАКТИВАЦИЯ
-- ─────────────────────────
local function deactivate()
	effectActive = false

	unblockCameraInput()
	removeBlur()
	restoreMovement()
	stopMusic()
	resetCamera()

	if characterAddedConn then
		characterAddedConn:Disconnect()
		characterAddedConn = nil
	end
end

-- ─────────────────────────
-- СЛЕЖЕНИЕ
-- ─────────────────────────
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if frame.Visible then
		activate()
	else
		deactivate()
	end
end)

if frame.Visible then
	activate()
end