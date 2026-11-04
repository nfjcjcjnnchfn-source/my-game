local TweenService = game:GetService("TweenService")

local sound = require(script.Parent.sound)
local anchorFix = require(script.Parent.anchorFix)

local fxButton = {}

function fxButton.bind(button, options)
	options = options or {}
	local hoverScale = options.hoverScale
	local clickScale = options.clickScale
	local duration = options.duration or 0.15
	local anim = (hoverScale ~= nil or clickScale ~= nil) and options.anim ~= false
	local onClick = options.onClick

	button.AutoButtonColor = false
	local sounds = sound.attach(button)

	local uiScale
	if anim then
		anchorFix.center(button)
		uiScale = button:FindFirstChildWhichIsA("UIScale")
		if not uiScale then
			uiScale = Instance.new("UIScale")
			uiScale.Parent = button
		end
		uiScale.Scale = 1
	end

	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local activeTween
	local hovering = false
	local clickToken = 0
	local enabled = true

	local function tween(scale)
		if not uiScale then
			return
		end
		if activeTween then
			activeTween:Cancel()
		end
		activeTween = TweenService:Create(uiScale, info, { Scale = scale })
		activeTween:Play()
	end

	if sound.hoverEnabled then
		button.MouseEnter:Connect(function()
			hovering = true
			if not enabled then
				return
			end
			sounds.playHover()
			if hoverScale then
				tween(hoverScale)
			end
		end)
		button.MouseLeave:Connect(function()
			hovering = false
			if not enabled then
				return
			end
			if hoverScale then
				tween(1)
			end
		end)
	end

	button.MouseButton1Click:Connect(function()
		if not enabled then
			return
		end
		sounds.playClick()
		if clickScale then
			clickToken += 1
			local token = clickToken
			tween(clickScale)
			task.delay(duration, function()
				if token ~= clickToken then
					return
				end
				tween(hovering and hoverScale or 1)
			end)
		end
		if onClick then
			onClick()
		end
	end)

	return {
		setEnabled = function(value)
			enabled = value
			if not value and uiScale then
				if activeTween then
					activeTween:Cancel()
				end
				uiScale.Scale = 1
			end
		end,
	}
end

return fxButton