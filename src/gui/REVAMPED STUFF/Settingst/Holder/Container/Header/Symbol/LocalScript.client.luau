local image = script.Parent

local TweenService = game:GetService("TweenService")

local originalPosition = image.Position
local originalRotation = image.Rotation

local floatInfo = TweenInfo.new(
	2.5, -- how long one movement takes
	Enum.EasingStyle.Sine,
	Enum.EasingDirection.InOut,
	-1, -- infinite loop
	true -- reverse back
)

local rotateInfo = TweenInfo.new(
	3,
	Enum.EasingStyle.Sine,
	Enum.EasingDirection.InOut,
	-1,
	true
)

local floatTween = TweenService:Create(
	image,
	floatInfo,
	{
		Position = UDim2.new(
			originalPosition.X.Scale,
			originalPosition.X.Offset,
			originalPosition.Y.Scale,
			originalPosition.Y.Offset - 6
		)
	}
)

local rotateTween = TweenService:Create(
	image,
	rotateInfo,
	{
		Rotation = originalRotation + 5
	}
)

floatTween:Play()
rotateTween:Play()