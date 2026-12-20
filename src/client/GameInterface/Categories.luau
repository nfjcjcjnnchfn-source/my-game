return function(rootGui)
	local tweenService = game:GetService("TweenService")
	local soundService = game:GetService("SoundService")

	local names = { "Gamepasses", "Codes", "Deals", "Potions", "Stats" }

	local hoverColor   = Color3.fromRGB(255, 255, 255)
	local hoverTime    = 0.15
	local resetTime    = 0.10
	local darkenFactor = 0.80

	local hoverSoundId = "rbxassetid://139800881181209"
	local clickSoundId = "rbxassetid://88442833509532"

	local popScale = 0.85
	local popTime  = 0.10

	local hoverSound = Instance.new("Sound")
	hoverSound.SoundId = hoverSoundId
	hoverSound.Volume = 1.5
	hoverSound.Parent = soundService

	local clickSound = Instance.new("Sound")
	clickSound.SoundId = clickSoundId
	clickSound.Volume = 1.5
	clickSound.Parent = soundService

	local function playSound(sound)
		sound.TimePosition = 0
		sound:Play()
	end

	local function norm(s)
		return (string.gsub(s, "%s", "")):lower()
	end
	local function isButton(o)
		return o:IsA("GuiButton")
	end
	local function isFrameLike(o)
		return o:IsA("GuiObject") and not o:IsA("GuiButton")
	end

	local function resolve(name, predicate)
		local target = norm(name)
		local node = rootGui
		while node do
			for _, d in ipairs(node:GetDescendants()) do
				if predicate(d) and norm(d.Name) == target then
					return d
				end
			end
			if node:IsA("ScreenGui") or node:IsA("PlayerGui") then break end
			node = node.Parent
		end
		return nil
	end

	local function centerAnchor(gui)
		local target = Vector2.new(0.5, 0.5)
		local old = gui.AnchorPoint
		if old == target then return end
		local size = gui.AbsoluteSize
		if size.X > 0 or size.Y > 0 then
			local dx = (target.X - old.X) * size.X
			local dy = (target.Y - old.Y) * size.Y
			local p = gui.Position
			gui.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
		end
		gui.AnchorPoint = target
	end

	local mainFrame = resolve("Main", isFrameLike)
	if not mainFrame then
		warn("[Каталог] Не найден Frame 'Main' рядом со скриптом (" .. rootGui:GetFullName() .. ")")
		return
	end

	local hoverInfo = TweenInfo.new(hoverTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local resetInfo = TweenInfo.new(resetTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local popInfo   = TweenInfo.new(popTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)

	local entries = {}
	local selectedName = nil

	local strokeTweens = {}
	local colorTweens = {}
	local scaleTweens = {}

	local function tweenStroke(name, info, color)
		local e = entries[name]
		local old = strokeTweens[name]
		if old then old:Cancel() end
		local t = tweenService:Create(e.stroke, info, { Color = color })
		strokeTweens[name] = t
		t:Play()
	end

	local function tweenButtonColor(name, info, color)
		local e = entries[name]
		local old = colorTweens[name]
		if old then old:Cancel() end
		local t = tweenService:Create(e.button, info, { BackgroundColor3 = color })
		colorTweens[name] = t
		t:Play()
	end

	local function popButton(name)
		local e = entries[name]
		local old = scaleTweens[name]
		if old then old:Cancel() end
		e.uiScale.Scale = 1
		local t = tweenService:Create(e.uiScale, popInfo, { Scale = popScale })
		scaleTweens[name] = t
		t:Play()
	end

	local function darken(c)
		return Color3.new(c.R * darkenFactor, c.G * darkenFactor, c.B * darkenFactor)
	end

	local function applySelected(name)
		local e = entries[name]
		tweenButtonColor(name, hoverInfo, darken(e.baseBtnColor))
		tweenStroke(name, hoverInfo, hoverColor)
		e.frame.Visible = true
		selectedName = name
	end

	local function clearSelected(name, fast)
		local e = entries[name]
		local info = fast and resetInfo or hoverInfo
		tweenButtonColor(name, info, e.baseBtnColor)
		tweenStroke(name, info, e.baseStrokeColor)
		e.frame.Visible = false
		if selectedName == name then selectedName = nil end
	end

	for _, name in ipairs(names) do
		local button = resolve(name, isButton)
		local frame  = resolve(name, isFrameLike)

		if not button then
			warn("[Каталог] Не найдена кнопка (TextButton) '" .. name .. "'")
		elseif not frame then
			warn("[Каталог] Не найден Frame категории '" .. name .. "'")
		else
			local stroke = button:FindFirstChildWhichIsA("UIStroke")
			if not stroke then
				warn("[Каталог] У кнопки '" .. name .. "' нет UIStroke")
			else
				local btn = button
				centerAnchor(btn)

				local uiScale = btn:FindFirstChildWhichIsA("UIScale")
				if not uiScale then
					uiScale = Instance.new("UIScale")
					uiScale.Scale = 1
					uiScale.Parent = btn
				end

				frame.Visible = false
				entries[name] = {
					button = btn,
					stroke = stroke,
					frame = frame,
					uiScale = uiScale,
					baseBtnColor = btn.BackgroundColor3,
					baseStrokeColor = stroke.Color,
				}
			end
		end
	end

	mainFrame.Visible = true

	for name, e in pairs(entries) do
		e.button.MouseEnter:Connect(function()
			playSound(hoverSound)
			if selectedName == name then return end
			tweenStroke(name, hoverInfo, hoverColor)
		end)

		e.button.MouseLeave:Connect(function()
			if selectedName == name then return end
			tweenStroke(name, hoverInfo, e.baseStrokeColor)
		end)

		e.button.Activated:Connect(function()
			playSound(clickSound)
			popButton(name)

			if selectedName == name then
				clearSelected(name, true)
				mainFrame.Visible = true
			else
				if selectedName then
					clearSelected(selectedName, false)
				else
					mainFrame.Visible = false
				end
				applySelected(name)
			end
		end)
	end
end
