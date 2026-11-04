local TweenService = game:GetService("TweenService")

local config = require(script.Parent.config)
local sound = require(script.Parent.sound)
local anchorFix = require(script.Parent.anchorFix)

local imageButton = {}

function imageButton.bind(button, options)
	options = options or {}
	local onClick = options.onClick

	local image = button:FindFirstChildWhichIsA("ImageLabel")
	local imageStroke = image and image:FindFirstChildWhichIsA("UIStroke")
	local buttonStroke = button:FindFirstChildWhichIsA("UIStroke")

	button.AutoButtonColor = false
	anchorFix.center(button)

	local uiScale = button:FindFirstChildWhichIsA("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Parent = button
	end
	uiScale.Scale = config.idleScale
	if image then
		image.ImageTransparency = config.idleTransparency
	end

	local imageStrokeIdle = imageStroke and imageStroke.Color or config.hoverStrokeColor
	local buttonStrokeIdle = buttonStroke and buttonStroke.Color or config.hoverStrokeColor

	local sounds = sound.attach(button)
	local hoverInfo = TweenInfo.new(config.hoverTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local clickInfo = TweenInfo.new(config.clickTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local activeTweens = {}
	local pulseToken = 0

	local function stop()
		for _, tween in ipairs(activeTweens) do
			tween:Cancel()
		end
		table.clear(activeTweens)
	end

	local function play(instance, info, goal)
		local tween = TweenService:Create(instance, info, goal)
		activeTweens[#activeTweens + 1] = tween
		tween:Play()
	end

	local function setState(hovered, info)
		stop()
		play(uiScale, info, { Scale = hovered and config.hoverScale or config.idleScale })
		if image then
			play(image, info, { ImageTransparency = hovered and config.hoverTransparency or config.idleTransparency })
		end
		if imageStroke then
			play(imageStroke, info, { Color = hovered and config.hoverStrokeColor or imageStrokeIdle })
		end
		if buttonStroke then
			play(buttonStroke, info, { Color = hovered and config.hoverStrokeColor or buttonStrokeIdle })
		end
	end

	local function resetIdle()
		stop()
		uiScale.Scale = config.idleScale
		if image then
			image.ImageTransparency = config.idleTransparency
		end
		if imageStroke then
			imageStroke.Color = imageStrokeIdle
		end
		if buttonStroke then
			buttonStroke.Color = buttonStrokeIdle
		end
	end

	button:GetPropertyChangedSignal("Visible"):Connect(function()
		if button.Visible then
			resetIdle()
		end
	end)

	if sound.hoverEnabled then
		button.MouseEnter:Connect(function()
			sounds.playHover()
			setState(true, hoverInfo)
		end)
		button.MouseLeave:Connect(function()
			setState(false, hoverInfo)
		end)
		button.MouseButton1Click:Connect(function()
			sounds.playClick()
			if onClick then
				onClick()
			end
		end)
	else
		button.MouseButton1Click:Connect(function()
			sounds.playClick()
			pulseToken += 1
			local token = pulseToken
			setState(true, clickInfo)
			task.delay(config.clickTime, function()
				if token == pulseToken then
					resetIdle()
				end
			end)
			if onClick then
				onClick()
			end
		end)
	end
end

return imageButton