local button = script.Parent
local outline = button:WaitForChild("HoverOutline")

local TweenService = game:GetService("TweenService")

-- Create sounds
local hoverSound = Instance.new("Sound")
hoverSound.SoundId = "rbxassetid://138744734909383"
hoverSound.Volume = 0.5
hoverSound.Parent = button

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://542332175"
clickSound.Volume = 0.5
clickSound.Parent = button


local originalSize = button.Size

local hoverSize = UDim2.new(
	originalSize.X.Scale * 1.02,
	originalSize.X.Offset,
	originalSize.Y.Scale * 1.02,
	originalSize.Y.Offset
)

local sizeTweenInfo = TweenInfo.new(
	0.25,
	Enum.EasingStyle.Back,
	Enum.EasingDirection.Out
)

local fadeTweenInfo = TweenInfo.new(
	0.25,
	Enum.EasingStyle.Quad,
	Enum.EasingDirection.Out
)

local growTween = TweenService:Create(
	button,
	sizeTweenInfo,
	{Size = hoverSize}
)

local shrinkTween = TweenService:Create(
	button,
	sizeTweenInfo,
	{Size = originalSize}
)

local showOutline = TweenService:Create(
	outline,
	fadeTweenInfo,
	{ImageTransparency = 0}
)

local hideOutline = TweenService:Create(
	outline,
	fadeTweenInfo,
	{ImageTransparency = 1}
)

-- Start invisible
outline.Image = "rbxassetid://119066332178844"
outline.ImageTransparency = 1


button.MouseEnter:Connect(function()
	growTween:Play()
	showOutline:Play()

	hoverSound:Play()
end)


button.MouseLeave:Connect(function()
	shrinkTween:Play()
	hideOutline:Play()
end)


button.MouseButton1Click:Connect(function()
	clickSound:Play()
end)