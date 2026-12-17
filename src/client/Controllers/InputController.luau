local userInputService = game:GetService("UserInputService")

local inputController = {}

local forwardKeys = { Enum.KeyCode.W, Enum.KeyCode.Up }
local backwardKeys = { Enum.KeyCode.S, Enum.KeyCode.Down }
local leftKeys = { Enum.KeyCode.A, Enum.KeyCode.Left }
local rightKeys = { Enum.KeyCode.D, Enum.KeyCode.Right }
local brakeKeys = { Enum.KeyCode.Space }

local zoomDelta = 0

local function isAnyDown(keys: { Enum.KeyCode }): boolean
	for _, key in keys do
		if userInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

local function isTyping(): boolean
	return userInputService:GetFocusedTextBox() ~= nil or game:GetService("GuiService").MenuIsOpen
end

inputController.blocked = isTyping

function inputController.onFire(callback: () -> ())
	userInputService.InputBegan:Connect(function(event, processed)
		if not processed and not isTyping() and event.UserInputType == Enum.UserInputType.MouseButton1 then
			callback()
		end
	end)
end

function inputController.getThrottle(): number
	if isTyping() then
		return 0
	end
	return (if isAnyDown(forwardKeys) then 1 else 0) - (if isAnyDown(backwardKeys) then 1 else 0)
end

function inputController.getSteer(): number
	if isTyping() then
		return 0
	end
	return (if isAnyDown(rightKeys) then 1 else 0) - (if isAnyDown(leftKeys) then 1 else 0)
end

function inputController.isBraking(): boolean
	return not isTyping() and isAnyDown(brakeKeys)
end

function inputController.getLookDelta(): Vector2
	return userInputService:GetMouseDelta()
end

function inputController.consumeZoom(): number
	local delta = zoomDelta
	zoomDelta = 0
	return delta
end

function inputController.start()
	userInputService.InputChanged:Connect(function(input, processed)
		if not processed and not isTyping() and input.UserInputType == Enum.UserInputType.MouseWheel then
			zoomDelta += input.Position.Z
		end
	end)
end

return inputController