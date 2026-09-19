local button = script.Parent
local pauseLabel = button:FindFirstChild("PauseLabel")

-- Сохраняем исходные значения
local originalColor = button.BackgroundColor3
local originalText = pauseLabel.Text

-- Цвет для паузы
local pausedColor = Color3.new(222/255, 81/255, 62/255)
local pausedText = "▶"

local isPaused = false

button.MouseButton1Click:Connect(function()
	isPaused = not isPaused
	if isPaused then
		button.BackgroundColor3 = pausedColor
		pauseLabel.Text = pausedText
	else
		button.BackgroundColor3 = originalColor
		pauseLabel.Text = originalText
	end
end)