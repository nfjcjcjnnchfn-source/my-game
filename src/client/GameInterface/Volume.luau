return function(rootGui)
	local players         = game:GetService("Players")
	local tweenService    = game:GetService("TweenService")
	local soundService    = game:GetService("SoundService")
	local workspace       = game:GetService("Workspace")

	local player    = players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGuiName = "Main"
	local frameName      = "Settings"
	local groupName      = "Group"
	local fillFrameName = nil
	local volumeLabelName = "Volume"
	local prevName       = "Previous"
	local nextName       = "Next"
	local anim1Name      = "Anim1"
	local anim2Name      = "Anim2"

	local stepPercent = 25
	local animTime    = 0.25
	local spawnScale  = 0.4
	local ease = TweenInfo.new(animTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local clickSoundId = "rbxassetid://88442833509532"
	local clickVolume   = 1.5
	local hoverSoundId = "rbxassetid://139800881181209"
	local hoverVolume   = 1

	local hoverScale = 1.10
	local clickScale = 0.95
	local hoverTime  = 0.15
	local clickTime  = 0.10

	local volume       = 100
	local baseFillSize = nil
	local musicGroup   = nil

	local fillFrame, volumeLabel
	local anim1, anim2, dotParent

	local centerPos, step, bigSize, smallSize, colorBig, colorSmall, tBig, tSmall

	local dots = {}

	local fxBase  = {}
	local fxConns = {}

	local function addU(a, b)
		return UDim2.new(a.X.Scale+b.X.Scale, a.X.Offset+b.X.Offset,
			a.Y.Scale+b.Y.Scale, a.Y.Offset+b.Y.Offset)
	end
	local function mulU(a, k)
		return UDim2.new(a.X.Scale*k, a.X.Offset*k, a.Y.Scale*k, a.Y.Offset*k)
	end
	local function subU(a, b)
		return UDim2.new(a.X.Scale-b.X.Scale, a.X.Offset-b.X.Offset,
			a.Y.Scale-b.Y.Scale, a.Y.Offset-b.Y.Offset)
	end
	local function scaleSize(base, f)
		return UDim2.new(base.X.Scale*f, base.X.Offset*f, base.Y.Scale*f, base.Y.Offset*f)
	end
	local function slotPos(i)
		return addU(centerPos, mulU(step, i))
	end

	local function applyAnchor(inst, anchor)
		if inst.AnchorPoint == anchor then return end
		local absSize = inst.AbsoluteSize
		local pos = inst.Position
		local dx = (anchor.X - inst.AnchorPoint.X) * absSize.X
		local dy = (anchor.Y - inst.AnchorPoint.Y) * absSize.Y
		inst.AnchorPoint = anchor
		inst.Position = UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
	end

	local clickSound = Instance.new("Sound")
	clickSound.Name    = "VolumeClickSound"
	clickSound.SoundId = clickSoundId
	clickSound.Volume  = clickVolume
	clickSound.Parent  = soundService

	local hoverSound = Instance.new("Sound")
	hoverSound.Name    = "VolumeHoverSound"
	hoverSound.SoundId = hoverSoundId
	hoverSound.Volume  = hoverVolume
	hoverSound.Parent  = soundService

	local function playSound(s)
		s.TimePosition = 0
		s:Play()
	end

	local activeTweens = {}

	local function tweenTo(inst, goal, destroy)
		local tw = tweenService:Create(inst, ease, goal)
		table.insert(activeTweens, { tween = tw, inst = inst, goal = goal, destroy = destroy })
		if destroy then
			tw.Completed:Connect(function()
				if inst and inst.Parent then inst:Destroy() end
			end)
		end
		tw:Play()
	end

	local function finalize()
		local list = activeTweens
		activeTweens = {}
		for _, r in ipairs(list) do
			r.tween:Cancel()
			if r.destroy then
				if r.inst and r.inst.Parent then r.inst:Destroy() end
			elseif r.inst and r.inst.Parent then
				for k, v in pairs(r.goal) do
					r.inst[k] = v
				end
			end
		end
	end

	local function isBig(slot) return slot == 0 end

	local function dotGoal(slot)
		return {
			Position          = slotPos(slot),
			Size              = isBig(slot) and bigSize or smallSize,
			ImageColor3       = isBig(slot) and colorBig or colorSmall,
			ImageTransparency = isBig(slot) and tBig or tSmall,
		}
	end

	local function newDot()
		local d = anim1:Clone()
		d.Name = "DotClone"
		d.Visible = true
		d.Parent = dotParent
		return d
	end

	local function setNow(label, goal)
		for k, v in pairs(goal) do label[k] = v end
	end

	local function clearDots()
		finalize()
		for _, dd in ipairs(dots) do
			if dd.label and dd.label.Parent then dd.label:Destroy() end
		end
		dots = {}
	end

	local function slotsForVolume(vol)
		if vol >= 100 then return { -1, 0 }
		elseif vol <= 0 then return { 0, 1 }
		else return { -1, 0, 1 } end
	end

	local function buildDots(vol)
		clearDots()
		for _, slot in ipairs(slotsForVolume(vol)) do
			local d = newDot()
			setNow(d, dotGoal(slot))
			table.insert(dots, { label = d, slot = slot })
		end
	end

	local function animateDots(shift, newVol)
		finalize()
		local kept = {}
		for _, dd in ipairs(dots) do
			local ns = dd.slot + shift
			if ns >= -1 and ns <= 1 then
				dd.slot = ns
				tweenTo(dd.label, dotGoal(ns), false)
				table.insert(kept, dd)
			else

				tweenTo(dd.label, {
					Position          = slotPos(ns),
					Size              = mulU(smallSize, spawnScale),
					ImageTransparency = 1,
				}, true)
			end
		end

		local enterSlot = (shift > 0) and -1 or 1
		local spawn = true
		if shift > 0 and newVol <= 0   then spawn = false end
		if shift < 0 and newVol >= 100 then spawn = false end
		if spawn then
			local d = newDot()
			local g = dotGoal(enterSlot)
			setNow(d, {
				Position          = g.Position,
				Size              = mulU(smallSize, spawnScale),
				ImageColor3       = g.ImageColor3,
				ImageTransparency = 1,
			})
			tweenTo(d, g, false)
			table.insert(kept, { label = d, slot = enterSlot })
		end

		dots = kept
	end

	local function fillGoal(vol)
		local k = vol / 100
		return { Size = UDim2.new(
			baseFillSize.X.Scale * k, baseFillSize.X.Offset * k,
			baseFillSize.Y.Scale,     baseFillSize.Y.Offset) }
	end

	local function setVolume(vol, animate)
		if volumeLabel then volumeLabel.Text = vol .. "%" end
		if animate then
			if fillFrame  then tweenTo(fillFrame, fillGoal(vol), false) end
			if musicGroup then tweenTo(musicGroup, { Volume = vol/100 }, false) end
		else
			if fillFrame  then setNow(fillFrame, fillGoal(vol)) end
			if musicGroup then musicGroup.Volume = vol/100 end
		end
	end

	local function onPrevious()
		if volume <= 0 then return end
		local newVol = volume - stepPercent
		animateDots(1, newVol)
		setVolume(newVol, true)
		volume = newVol
	end

	local function onNext()
		if volume >= 100 then return end
		local newVol = volume + stepPercent
		animateDots(-1, newVol)
		setVolume(newVol, true)
		volume = newVol
	end

	local function setupButtonFX(button, onClick)
		local name = button.Name
		if not fxBase[name] then fxBase[name] = button.Size end
		local base = fxBase[name]

		applyAnchor(button, Vector2.new(0.5, 0.5))

		local st = { hovering = false, clicking = false, tween = nil }

		local function to(factor, dur, onDone)
			if st.tween then st.tween:Cancel() end
			local tw = tweenService:Create(
				button,
				TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = scaleSize(base, factor) }
			)
			st.tween = tw
			if onDone then
				tw.Completed:Connect(function(state)
					if state == Enum.PlaybackState.Completed then onDone() end
				end)
			end
			tw:Play()
		end

		table.insert(fxConns, button.MouseEnter:Connect(function()
			st.hovering = true
			playSound(hoverSound)
			if not st.clicking then to(hoverScale, hoverTime) end
		end))

		table.insert(fxConns, button.MouseLeave:Connect(function()
			st.hovering = false
			if not st.clicking then to(1.0, hoverTime) end
		end))

		table.insert(fxConns, button.Activated:Connect(function()
			playSound(clickSound)
			st.clicking = true
			to(clickScale, clickTime, function()
				st.clicking = false
				to(st.hovering and hoverScale or 1.0, clickTime)
			end)
			if onClick then onClick() end
		end))
	end

	local function ensureSoundGroup()
		if musicGroup then return end
		musicGroup = soundService:FindFirstChild("MusicVolumeGroup")
		if not musicGroup then
			musicGroup = Instance.new("SoundGroup")
			musicGroup.Name = "MusicVolumeGroup"
			musicGroup.Volume = volume / 100
			musicGroup.Parent = soundService
		end
		local folder = workspace:WaitForChild("Sounds")
		for _, s in ipairs(folder:GetChildren()) do
			if s:IsA("Sound") then s.SoundGroup = musicGroup end
		end
		folder.ChildAdded:Connect(function(c)
			if c:IsA("Sound") then c.SoundGroup = musicGroup end
		end)
	end

	local function bind()
		local screenGui = playerGui:WaitForChild(screenGuiName)
		local frame     = screenGui:WaitForChild(frameName)
		local group     = frame:WaitForChild(groupName)

		fillFrame = fillFrameName and group:WaitForChild(fillFrameName)
			or group:FindFirstChildWhichIsA("Frame")
		volumeLabel = frame:FindFirstChild(volumeLabelName, true)
		anim1 = frame:FindFirstChild(anim1Name, true)
		anim2 = frame:FindFirstChild(anim2Name, true)
		local prevBtn = frame:FindFirstChild(prevName, true)
		local nextBtn = frame:FindFirstChild(nextName, true)

		task.wait()

		if fillFrame then applyAnchor(fillFrame, Vector2.new(0, 0.5)) end
		if fillFrame and not baseFillSize then baseFillSize = fillFrame.Size end

		applyAnchor(anim1, Vector2.new(0.5, 0.5))
		applyAnchor(anim2, Vector2.new(0.5, 0.5))

		centerPos  = anim1.Position
		step       = subU(anim1.Position, anim2.Position)
		bigSize    = anim1.Size
		smallSize  = anim2.Size
		colorBig   = anim1.ImageColor3
		colorSmall = anim2.ImageColor3
		tBig       = anim1.ImageTransparency
		tSmall     = anim2.ImageTransparency
		dotParent  = anim1.Parent

		anim1.Visible = false
		anim2.Visible = false

		task.spawn(ensureSoundGroup)

		buildDots(volume)
		setVolume(volume, false)

		for _, c in ipairs(fxConns) do c:Disconnect() end
		fxConns = {}
		setupButtonFX(prevBtn, onPrevious)
		setupButtonFX(nextBtn, onNext)
	end

	bind()
end
