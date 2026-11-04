local TweenService = game:GetService("TweenService")

local config = require(script.Parent.config)
local sound = require(script.Parent.sound)
local anchorFix = require(script.Parent.anchorFix)

local hoverScaleButton = {}

function hoverScaleButton.bind(button, options)
	options = options or {}
	local scaleTarget = options.scale or config.idleScale
	local duration = options.duration or config.hoverTime
	local anchor = options.anchor or Vector2.new(0.5, 0.5)
	local grow = options.grow or "uniform"
	local onClick = options.onClick
	local uses = scaleTarget ~= config.idleScale

	button.AutoButtonColor = false
	local sounds = sound.attach(button)

	local target
	local hoverGoal
	local idleGoal

	if uses then
		anchorFix.set(button, anchor)
		if grow == "uniform" then
			local uiScale = button:FindFirstChildWhichIsA("UIScale")
			if not uiScale then
				uiScale = Instance.new("UIScale")
				uiScale.Parent = button
			end
			uiScale.Scale = config.idleScale
			target = uiScale
			idleGoal = { Scale = config.idleScale }
			hoverGoal = { Scale = scaleTarget }
		else
			local baseSize = button.Size
			target = button
			idleGoal = { Size = baseSize }
			if grow == "x" then
				hoverGoal = {
					Size = UDim2.new(
						baseSize.X.Scale * scaleTarget,
						baseSize.X.Offset * scaleTarget,
						baseSize.Y.Scale,
						baseSize.Y.Offset
					),
				}
			else
				hoverGoal = {
					Size = UDim2.new(
						baseSize.X.Scale,
						baseSize.X.Offset,
						baseSize.Y.Scale * scaleTarget,
						baseSize.Y.Offset * scaleTarget
					),
				}
			end
		end
	end

	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local activeTween
	local pulseToken = 0

	local function tweenTo(goal)
		if not target then
			return
		end
		if activeTween then
			activeTween:Cancel()
		end
		activeTween = TweenService:Create(target, info, goal)
		activeTween:Play()
	end

	if sound.hoverEnabled then
		button.MouseEnter:Connect(function()
			sounds.playHover()
			tweenTo(hoverGoal)
		end)
		button.MouseLeave:Connect(function()
			tweenTo(idleGoal)
		end)
	end

	button.MouseButton1Click:Connect(function()
		sounds.playClick()
		if not sound.hoverEnabled and target then
			pulseToken += 1
			local token = pulseToken
			tweenTo(hoverGoal)
			task.delay(duration, function()
				if token == pulseToken then
					tweenTo(idleGoal)
				end
			end)
		end
		if onClick then
			onClick()
		end
	end)
end

return hoverScaleButton