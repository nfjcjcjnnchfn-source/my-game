local frame = script.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local BlockPlayerMovementEvent = ReplicatedStorage:WaitForChild("BlockPlayerMovement")

local movementBlocked = false

local function fireBlockMovement(block)
	BlockPlayerMovementEvent:FireServer(block)
	movementBlocked = block
end

local function onFrameVisibleChanged()
	fireBlockMovement(frame.Visible)
end

frame:GetPropertyChangedSignal("Visible"):Connect(onFrameVisibleChanged)

-- При респавне обязательно заново применяем состояние
LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.2)
	fireBlockMovement(movementBlocked)
end)

-- Первый запуск
onFrameVisibleChanged()