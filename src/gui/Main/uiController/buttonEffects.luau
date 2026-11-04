local TweenService = game:GetService("TweenService")

local buttonEffects = {}

local function centerAnchor(element)
	local anchor = element.AnchorPoint
	local dx = 0.5 - anchor.X
	local dy = 0.5 - anchor.Y
	local size = element.Size
	local position = element.Position
	element.Position = UDim2.new(
		position.X.Scale + size.X.Scale * dx,
		position.X.Offset + size.X.Offset * dx,
		position.Y.Scale + size.Y.Scale * dy,
		position.Y.Offset + size.Y.Offset * dy
	)
	element.AnchorPoint = Vector2.new(0.5, 0.5)
end

local function ensureScale(element)
	local scale = element:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = element
	end
	return scale
end

function buttonEffects.bind(button, deps)
	local config = deps.config
	local imageLabel = button:FindFirstChildOfClass("ImageLabel")
	local textLabel = button:FindFirstChildOfClass("TextLabel")
	if not imageLabel then
		return
	end

	centerAnchor(imageLabel)
	if textLabel then
		centerAnchor(textLabel)
	end

	local imageScale = ensureScale(imageLabel)
	local textScale = textLabel and ensureScale(textLabel)

	imageScale.Scale = config.baseScale
	if textScale then
		textScale.Scale = config.baseScale
	end

	local basePosition = imageLabel.Position
	local raisedPosition = basePosition - UDim2.fromScale(0, config.imageRaise)
	local tweenInfo = TweenInfo.new(config.tweenTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local hovered = false
	local token = 0
	local scaleTween, positionTween, textTween

	local function playScale(target)
		if scaleTween then
			scaleTween:Cancel()
		end
		scaleTween = TweenService:Create(imageScale, tweenInfo, { Scale = target })
		scaleTween:Play()
		return scaleTween
	end

	local function playPosition(target)
		if positionTween then
			positionTween:Cancel()
		end
		positionTween = TweenService:Create(imageLabel, tweenInfo, { Position = target })
		positionTween:Play()
	end

	local function playText(target)
		if not textScale then
			return
		end
		if textTween then
			textTween:Cancel()
		end
		textTween = TweenService:Create(textScale, tweenInfo, { Scale = target })
		textTween:Play()
	end

	local function settle()
		token += 1
		if hovered then
			playScale(config.imageHoverScale)
			playPosition(raisedPosition)
			playText(config.textHoverScale)
		else
			playScale(config.baseScale)
			playPosition(basePosition)
			playText(config.baseScale)
		end
	end

	local function pulse()
		token += 1
		local current = token
		local peak = hovered and config.imageHoverScale or config.baseScale
		local down = playScale(peak * config.clickShrink)
		down.Completed:Once(function(state)
			if current ~= token or state ~= Enum.PlaybackState.Completed then
				return
			end
			playScale(hovered and config.imageHoverScale or config.baseScale)
		end)
	end

	if deps.hoverEnabled then
		button.MouseEnter:Connect(function()
			hovered = true
			deps.playHover()
			settle()
		end)
		button.MouseLeave:Connect(function()
			hovered = false
			settle()
		end)
	end

	button.MouseButton1Click:Connect(function()
		deps.playClick()
		pulse()
	end)
end

return buttonEffects