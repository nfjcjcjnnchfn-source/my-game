local TweenService = game:GetService("TweenService")
local policeButton = script.Parent
local frame = policeButton.Parent
local police1Button = frame:FindFirstChild("Citizen1Button")

if not police1Button then
	warn("Citizen1Button not found in the same Frame!")
	return
end

local tweenTime = 0.3

-- Сохр��няем исхо
local originalPosition = policeButton.Position
local originalSize = policeButton.Size

local function tweenTo(targetPosition, targetSize)
	local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(policeButton, tweenInfo, {
		Position = targetPosition,
		Size = targetSize
	})
	tween:Play()
end

policeButton.MouseEnter:Connect(function()
	tweenTo(police1Button.Position, police1Button.Size)
end)

policeButton.MouseLeave:Connect(function()
	tweenTo(originalPosition, originalSize)
end)