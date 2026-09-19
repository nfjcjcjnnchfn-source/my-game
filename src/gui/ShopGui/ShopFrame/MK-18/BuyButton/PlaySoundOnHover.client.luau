local textButton = script.Parent
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://9083627113"
sound.Parent = textButton

textButton.MouseEnter:Connect(function()
	sound:Play()
end)

