return function(rootGui)
	local players         = game:GetService("Players")
	local tweenService    = game:GetService("TweenService")
	local soundService    = game:GetService("SoundService")
	local runService      = game:GetService("RunService")

	local player    = players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGuiName = "Main"
	local frameName      = "Settings"
	local pingLabelName = "Ping"

	local moveTime     = 0.15
	local shiftScaleX = 0.075
	local pressedColor = Color3.fromRGB(217, 83, 83)
	local anchorPoint  = Vector2.new(0.5, 0.5)
	local tweenInfo    = TweenInfo.new(moveTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local clickSoundId = "rbxassetid://127105730240202"
	local clickVolume   = 1.5

	local updateInterval = 0.1

	local clickSound = Instance.new("Sound")
	clickSound.Name    = "UIClickSound"
	clickSound.SoundId = clickSoundId
	clickSound.Volume  = clickVolume
	clickSound.Parent  = soundService

	local function playClick()
		clickSound.TimePosition = 0
		clickSound:Play()
	end

	local pingLabel     = nil
	local fpsConn       = nil
	local displayThread = nil
	local frameCount    = 0
	local lastClock     = os.clock()

	local function startPingDisplay()
		if fpsConn then return end
		frameCount = 0
		lastClock  = os.clock()

		fpsConn = runService.RenderStepped:Connect(function()
			frameCount = frameCount + 1
		end)

		displayThread = task.spawn(function()
			while true do
				task.wait(updateInterval)
				if not pingLabel then break end
				local now = os.clock()
				local dt  = now - lastClock
				local fps = (dt > 0) and math.floor(frameCount / dt + 0.5) or 0
				frameCount = 0
				lastClock  = now

				local ping = math.floor(player:GetNetworkPing() * 1000 + 0.5)
				pingLabel.Text = ("FPS: %d; Ping: %d"):format(fps, ping)
			end
		end)
	end

	local function stopPingDisplay()
		if fpsConn then fpsConn:Disconnect(); fpsConn = nil end
		if displayThread then task.cancel(displayThread); displayThread = nil end
	end

	local function muteOn()
		player:SetAttribute("ReefMuted",true)
		local m = require(script.Parent:WaitForChild("Music"))
		if m then m.pause() end
	end
	local function muteOff()
		player:SetAttribute("ReefMuted",false)
		local m = require(script.Parent:WaitForChild("Music"))
		if m then m.resume() end
	end

	local function pingOn()
		if pingLabel then
			pingLabel.Visible = true
			startPingDisplay()
		end
	end
	local function pingOff()
		if pingLabel then
			pingLabel.Visible = false
		end
		stopPingDisplay()
	end

	local buttons = {
		{ name = "Mute", onActivate = muteOn, onDeactivate = muteOff },
		{ name = "Ping", onActivate = pingOn, onDeactivate = pingOff },
	}

	local states = {}

	local function getState(name)
		if not states[name] then states[name] = { toggled = false } end
		return states[name]
	end

	local function pressedPos(basePos)
		return UDim2.new(
			basePos.X.Scale + shiftScaleX, basePos.X.Offset,
			basePos.Y.Scale, basePos.Y.Offset
		)
	end

	local function applyAnchorPoint(button)
		local old = button.AnchorPoint
		if old == anchorPoint then return end
		local absSize = button.AbsoluteSize
		local pos = button.Position
		local dx = (anchorPoint.X - old.X) * absSize.X
		local dy = (anchorPoint.Y - old.Y) * absSize.Y
		button.AnchorPoint = anchorPoint
		button.Position = UDim2.new(pos.X.Scale, pos.X.Offset + dx, pos.Y.Scale, pos.Y.Offset + dy)
	end

	local function animateTo(button, st, targetPos, targetColor)
		if st.tween then st.tween:Cancel() end
		st.tween = tweenService:Create(button, tweenInfo, {
			Position = targetPos,
			BackgroundColor3 = targetColor,
		})
		st.tween:Play()
	end

	local function onClick(cfg, button, st)
		st.toggled = not st.toggled
		if st.toggled then
			animateTo(button, st, pressedPos(st.basePos), pressedColor)
			cfg.onActivate()
		else
			animateTo(button, st, st.basePos, st.origColor)
			cfg.onDeactivate()
		end
		playClick()
	end

	local function bind()
		local screenGui = playerGui:WaitForChild(screenGuiName)
		local frame     = screenGui:WaitForChild(frameName)
		pingLabel       = screenGui:WaitForChild(pingLabelName)
		if not frame:FindFirstChild("RebirthShake") then
			local toggle=Instance.new("TextButton")
			toggle.Name="RebirthShake"
			toggle.AnchorPoint=Vector2.new(0.5,0)
			toggle.Position=UDim2.fromScale(0.5,1.025)
			toggle.Size=UDim2.fromScale(0.64,0.105)
			toggle.Font=Enum.Font.GothamBold
			toggle.TextScaled=true
			toggle.TextColor3=Color3.new(1,1,1)
			toggle.ZIndex=frame.ZIndex+5
			Instance.new("UICorner",toggle).CornerRadius=UDim.new(0.24,0)
			local function draw()
				local off=player:GetAttribute("NoRebirthShake")
				toggle.Text=off and "Camera shake: OFF" or "Camera shake: ON"
				toggle.BackgroundColor3=off and Color3.fromRGB(89,96,124) or Color3.fromRGB(41,122,174)
			end
			draw()
			toggle.Activated:Connect(function()
				player:SetAttribute("NoRebirthShake",not player:GetAttribute("NoRebirthShake"))
				draw()
				playClick()
			end)
			toggle.Parent=frame
		end

		for _, cfg in ipairs(buttons) do
			local button = frame:WaitForChild(cfg.name)
			local st = getState(cfg.name)

			applyAnchorPoint(button)

			if not st.basePos   then st.basePos   = button.Position end
			if not st.origColor then st.origColor = button.BackgroundColor3 end

			button.AutomaticSize = Enum.AutomaticSize.None

			if st.toggled then
				button.Position = pressedPos(st.basePos)
				button.BackgroundColor3 = pressedColor
				cfg.onActivate()
			else
				button.Position = st.basePos
				button.BackgroundColor3 = st.origColor
				cfg.onDeactivate()
			end

			if st.conn then st.conn:Disconnect() end
			st.conn = button.Activated:Connect(function()
				onClick(cfg, button, st)
			end)
		end
	end

	bind()
end
