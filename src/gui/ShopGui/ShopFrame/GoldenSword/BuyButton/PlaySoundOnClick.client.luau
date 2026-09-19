local textButton = script.Parent
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://1673280232"
sound.Parent = textButton -- Можно также сделать родительским элементом SoundService или сам скрипт

textButton.MouseButton1Click:Connect(function()
	sound:Play()
end)

