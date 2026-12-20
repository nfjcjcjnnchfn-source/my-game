return function(rootGui)
	local tweenService = game:GetService("TweenService")
	local soundService = game:GetService("SoundService")
	local players = game:GetService("Players")
	players.LocalPlayer:WaitForChild("PlayerGui")

	local duration   = 0.15
	local grow       = 1.10
	local shrink     = 0.95
	local moveBtn   = 0.10
	local infoMove  = 0.05
	local infoGrow  = 1.04

	local infoMult = {
		shop     = 13,
		settings = 17.25,
		teleport = 16.5,
	}

	local hoverSoundId = "rbxassetid://139800881181209"
	local clickSoundId = "rbxassetid://88442833509532"
	local soundVolume   = 1.5

	local ease = Enum.EasingStyle.Quad
	local dir  = Enum.EasingDirection.Out
	local transitionInfo      = TweenInfo.new(duration, ease, dir)
	local twInfo = TweenInfo.new(duration * 0.5, ease, dir, 0, false, duration * 0.5)

	local reactions = {
		shop     = { settings = "down", teleport = "down" },
		settings = { shop = "up",       teleport = "down" },
		teleport = { shop = "up",       settings = "up"   },
	}

	local gui = rootGui

	local function req(parent, name)
		local o = parent:FindFirstChild(name)
		assert(o, "Не найден элемент: " .. name)
		return o
	end

	local frames = {
		shop     = req(gui, "ShopF"),
		settings = req(gui, "SettingsF"),
		teleport = req(gui, "TeleportF"),
	}
	local infoGroups = {
		shop     = req(gui, "Group1"),
		settings = req(gui, "Group2"),
		teleport = req(gui, "Group3"),
	}
	local btnNames = {
		shop = "Shop", settings = "Settings", teleport = "Teleport",
	}

	local function scaleSize(u, f)
		return UDim2.new(u.X.Scale * f, math.round(u.X.Offset * f), u.Y.Scale * f, math.round(u.Y.Offset * f))
	end

	local function movePos(u, dx, dy)
		return UDim2.new(u.X.Scale + dx, u.X.Offset, u.Y.Scale + dy, u.Y.Offset)
	end

	local function anchorCenter(o)
		local parent = o.Parent
		if not (parent and parent:IsA("GuiObject")) then
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			return
		end
		local guard = 0
		while parent.AbsoluteSize.X == 0 and guard < 120 do
			task.wait(); guard = guard + 1
		end
		local pPos, pSize = parent.AbsolutePosition, parent.AbsoluteSize
		if pSize.X == 0 or pSize.Y == 0 then
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			return
		end
		local center = o.AbsolutePosition + o.AbsoluteSize / 2
		local rel = center - pPos
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = UDim2.fromScale(rel.X / pSize.X, rel.Y / pSize.Y)
	end

	local function makeSound(id)
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = soundVolume
		s.Parent = soundService
		return s
	end
	local hoverSound = makeSound(hoverSoundId)
	local clickSound = makeSound(clickSoundId)

	local function playSound(template)
		local s = template:Clone()
		s.Parent = soundService
		s.Ended:Once(function() s:Destroy() end)
		s:Play()
		task.delay(10, function() if s.Parent then s:Destroy() end end)
	end

	local buttons = {}
	local infos = {}
	local managed = {}

	for name, frame in pairs(frames) do
		local btn  = req(frame, btnNames[name])
		local glow = req(frame, "Glow")
		anchorCenter(btn)
		anchorCenter(glow)
		glow.ImageTransparency = 1
		buttons[name] = { btn = btn, glow = glow, pos = btn.Position, size = btn.Size }
		table.insert(managed, btn)
		table.insert(managed, glow)
	end

	for name, group in pairs(infoGroups) do
		local info = req(group, "Info")
		anchorCenter(info)
		table.insert(infos, {
			obj = info, owner = name, mult = infoMult[name] or 1,
			pos = info.Position, size = info.Size,
		})
		table.insert(managed, info)
	end

	local active = {}
	for _, o in ipairs(managed) do active[o] = {} end

	local function cancelAll()
		for _, o in ipairs(managed) do
			for _, tw in ipairs(active[o]) do tw:Cancel() end
			active[o] = {}
		end
	end

	local function play(o, tweenInfo, goal)
		local tw = tweenService:Create(o, tweenInfo, goal)
		table.insert(active[o], tw)
		tw:Play()
	end

	local function setState(state)
		cancelAll()
		local reaction = reactions[state]

		for name, b in pairs(buttons) do
			if name == state then

				play(b.btn, transitionInfo, { Size = scaleSize(b.size, grow), Position = b.pos })
			else
				local dir = reaction and reaction[name]
				if dir then
					local dy = (dir == "up") and -moveBtn or moveBtn
					play(b.btn, transitionInfo, { Size = scaleSize(b.size, shrink), Position = movePos(b.pos, 0, dy) })
				else
					play(b.btn, transitionInfo, { Size = b.size, Position = b.pos })
				end
			end
			play(b.glow, transitionInfo, { ImageTransparency = (name == state) and 0 or 1 })
		end

		for _, info in ipairs(infos) do
			if info.owner == state then
				play(info.obj, transitionInfo, { Position = movePos(info.pos, infoMove * info.mult, 0) })
				play(info.obj, twInfo, { Size = scaleSize(info.size, infoGrow) })
			else
				play(info.obj, transitionInfo, { Position = info.pos })
				play(info.obj, transitionInfo, { Size = info.size })
			end
		end
	end

	local hovered = nil

	for name, b in pairs(buttons) do
		b.btn.MouseEnter:Connect(function()
			hovered = name
			playSound(hoverSound)
			setState(name)
		end)
		b.btn.MouseLeave:Connect(function()
			if hovered == name then
				hovered = nil
				setState("none")
			end
		end)
		b.btn.Activated:Connect(function()
			playSound(clickSound)
		end)
	end
end
