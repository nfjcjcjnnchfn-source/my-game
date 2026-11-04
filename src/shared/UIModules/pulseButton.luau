local TweenService = game:GetService("TweenService")

local config = require(script.Parent.config)
local sound = require(script.Parent.sound)
local anchorFix = require(script.Parent.anchorFix)

local pulseButton = {}

function pulseButton.bind(button, options)
	options = options or {}
	local onClick = options.onClick

	button.AutoButtonColor = false
	anchorFix.center(button)

	local uiScale = button:FindFirstChildWhichIsA("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Parent = button
	end
	uiScale.Scale = config.idleScale

	local sounds = sound.attach(button)
	local info = TweenInfo.new(config.gridTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local activeTween
	local hovering = false
	local clickToken = 0

	local function tweenScale(scale)
		if activeTween then
			activeTween:Cancel()
		end
		activeTween = TweenService:Create(uiScale, info, { Scale = scale })
		activeTween:Play()
	end

	if sound.hoverEnabled then
		button.MouseEnter:Connect(function()
			hovering = true
			sounds.playHover()
			tweenScale(config.gridHoverScale)
		end)
		button.MouseLeave:Connect(function()
			hovering = false
			tweenScale(config.idleScale)
		end)
	end

	button.MouseButton1Click:Connect(function()
		sounds.playClick()
		clickToken += 1
		local token = clickToken
		tweenScale(config.gridClickScale)
		task.delay(config.gridTime, function()
			if token ~= clickToken then
				return
			end
			tweenScale(hovering and config.gridHoverScale or config.idleScale)
		end)
		if onClick then
			onClick()
		end
	end)
end

return pulseButton