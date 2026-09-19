-- Create hover sound
local hoverSound = Instance.new("Sound")
hoverSound.Name = "HoverSound"
hoverSound.SoundId = "rbxassetid://119354387183704"
hoverSound.Volume = 1
hoverSound.Parent = script.Parent

-- Create click sound
local clickSound = Instance.new("Sound")
clickSound.Name = "ClickSound"
clickSound.SoundId = "rbxassetid://87437544236708"
clickSound.Volume = 1
clickSound.Parent = script.Parent

local button = script.Parent

button.MouseEnter:Connect(function()
    hoverSound:Play()
end)

button.MouseButton1Click:Connect(function()
    clickSound:Play()
end)

