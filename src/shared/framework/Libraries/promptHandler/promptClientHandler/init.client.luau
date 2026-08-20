local UserInputService       = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService           = game:GetService("TweenService")
local TextService            = game:GetService("TextService")
local Players                = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local GamepadButtonImage = {
	[Enum.KeyCode.ButtonX] = "rbxasset://textures/ui/Controls/xboxX.png",
	[Enum.KeyCode.ButtonY] = "rbxasset://textures/ui/Controls/xboxY.png",
	[Enum.KeyCode.ButtonA] = "rbxasset://textures/ui/Controls/xboxA.png",
	[Enum.KeyCode.ButtonB] = "rbxasset://textures/ui/Controls/xboxB.png",
	[Enum.KeyCode.DPadLeft] = "rbxasset://textures/ui/Controls/dpadLeft.png",
	[Enum.KeyCode.DPadRight] = "rbxasset://textures/ui/Controls/dpadRight.png",
	[Enum.KeyCode.DPadUp] = "rbxasset://textures/ui/Controls/dpadUp.png",
	[Enum.KeyCode.DPadDown] = "rbxasset://textures/ui/Controls/dpadDown.png",
	[Enum.KeyCode.ButtonSelect] = "rbxasset://textures/ui/Controls/xboxView.png",
	[Enum.KeyCode.ButtonStart] = "rbxasset://textures/ui/Controls/xboxmenu.png",
	[Enum.KeyCode.ButtonL1] = "rbxasset://textures/ui/Controls/xboxLB.png",
	[Enum.KeyCode.ButtonR1] = "rbxasset://textures/ui/Controls/xboxRB.png",
	[Enum.KeyCode.ButtonL2] = "rbxasset://textures/ui/Controls/xboxLT.png",
	[Enum.KeyCode.ButtonR2] = "rbxasset://textures/ui/Controls/xboxRT.png",
	[Enum.KeyCode.ButtonL3] = "rbxasset://textures/ui/Controls/xboxLS.png",
	[Enum.KeyCode.ButtonR3] = "rbxasset://textures/ui/Controls/xboxRS.png",
	[Enum.KeyCode.Thumbstick1] = "rbxasset://textures/ui/Controls/xboxLSDirectional.png",
	[Enum.KeyCode.Thumbstick2] = "rbxasset://textures/ui/Controls/xboxRSDirectional.png",
}

local KeyboardButtonImage = {
	[Enum.KeyCode.Backspace] = "rbxasset://textures/ui/Controls/backspace.png",
	[Enum.KeyCode.Return] = "rbxasset://textures/ui/Controls/return.png",
	[Enum.KeyCode.LeftShift] = "rbxasset://textures/ui/Controls/shift.png",
	[Enum.KeyCode.RightShift] = "rbxasset://textures/ui/Controls/shift.png",
	[Enum.KeyCode.Tab] = "rbxasset://textures/ui/Controls/tab.png",
}

local KeyboardButtonIconMapping = {
	["'"] = "rbxasset://textures/ui/Controls/apostrophe.png",
	[","] = "rbxasset://textures/ui/Controls/comma.png",
	["`"] = "rbxasset://textures/ui/Controls/graveaccent.png",
	["."] = "rbxasset://textures/ui/Controls/period.png",
	[" "] = "rbxasset://textures/ui/Controls/spacebar.png",
}

local KeyCodeToTextMapping = {
	[Enum.KeyCode.LeftControl] = "Ctrl",
	[Enum.KeyCode.RightControl] = "Ctrl",
	[Enum.KeyCode.LeftAlt] = "Alt",
	[Enum.KeyCode.RightAlt] = "Alt",
	[Enum.KeyCode.F1] = "F1",
	[Enum.KeyCode.F2] = "F2",
	[Enum.KeyCode.F3] = "F3",
	[Enum.KeyCode.F4] = "F4",
	[Enum.KeyCode.F5] = "F5",
	[Enum.KeyCode.F6] = "F6",
	[Enum.KeyCode.F7] = "F7",
	[Enum.KeyCode.F8] = "F8",
	[Enum.KeyCode.F9] = "F9",
	[Enum.KeyCode.F10] = "F10",
	[Enum.KeyCode.F11] = "F11",
	[Enum.KeyCode.F12] = "F12",
}

local function getScreenGui()
	local screenGui = PlayerGui:FindFirstChild("ProximityPrompts")
	if screenGui == nil then
		screenGui = Instance.new("ScreenGui")
		screenGui.Name = "ProximityPrompts"
		screenGui.ResetOnSpawn = false
		screenGui.Parent = PlayerGui
	end
	return screenGui
end

local function createCustomPrompt(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	local urbanGui = getScreenGui()
	if not urbanGui then
		return function() end
	end

	local promptUI = script.promptUI:Clone()
	promptUI.Name    = "ActivePrompt"
	promptUI.Parent  = urbanGui

	promptUI.Adornee  = prompt.Parent
	promptUI.Enabled  = true

	-- LOCALIZAR SUBNODOS DE LA PLANTILLA
	local mainFrame			= promptUI:FindFirstChild("main")
	local interactButton	= promptUI:FindFirstChild("interact")

	local barFrame			= mainFrame:FindFirstChild("bar")
	local progressBar		= barFrame:FindFirstChild("progress")

	local textFrame			= mainFrame:FindFirstChild("text")
	local actionLabel		= textFrame and textFrame:FindFirstChild("actionText")
	local objectLabel		= textFrame and textFrame:FindFirstChild("objectText")

	local keyFrame         = mainFrame:FindFirstChild("input"):FindFirstChild("Frame"):FindFirstChild("key")
	local keyLabel         = keyFrame   and keyFrame:FindFirstChild("key")

	if (not actionLabel) or (not keyLabel) or (not progressBar) or (not objectLabel) then
		warn("La plantilla 'promptUI' no tiene los nodos esperados (actionF/action, key/action, bar/progress).")
		promptUI:Destroy()
		return function() end
	end

	-- ------ CONFIGURAR TEXTOS Y GRÁFICOS INICIALES ------
	local function updateUIFromPrompt()
		actionLabel.Text			= prompt.ActionText or ""
		actionLabel.AutoLocalize	= prompt.AutoLocalize
		actionLabel.RootLocalizationTable = prompt.RootLocalizationTable

		objectLabel.Text			= prompt.ObjectText or ""
		objectLabel.AutoLocalize	= prompt.AutoLocalize
		objectLabel.RootLocalizationTable = prompt.RootLocalizationTable

		keyLabel.Text       = ""
		keyLabel.AutoLocalize       = prompt.AutoLocalize
		keyLabel.RootLocalizationTable = prompt.RootLocalizationTable

		if prompt.ObjectText == "" then
			actionLabel.AnchorPoint = Vector2.new(0, 0.5)
			actionLabel.Position = UDim2.new(0, 0,0.5, 0)
		end

		local buttonTextString = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
		local imagePath
		if inputType == Enum.ProximityPromptInputType.Gamepad then
			imagePath = GamepadButtonImage[prompt.GamepadKeyCode]
		else
			imagePath = KeyboardButtonImage[prompt.KeyboardKeyCode] 
				or KeyboardButtonIconMapping[buttonTextString]
		end

		local existingImage = keyFrame:FindFirstChild("ButtonImage")
		if imagePath then
			if not existingImage then
				local icon = Instance.new("ImageLabel")
				icon.Name             = "ButtonImage"
				icon.Size             = UDim2.fromOffset(24, 24)
				icon.AnchorPoint      = Vector2.new(0.5, 0.5)
				icon.Position         = UDim2.fromScale(0.5, 0.5)
				icon.BackgroundTransparency = 1
				icon.ImageTransparency      = 1
				icon.Parent           = keyFrame
			end
			existingImage = keyFrame:FindFirstChild("ButtonImage")
			existingImage.Image      = imagePath
			existingImage.ImageTransparency = 0
			keyLabel.Text            = ""
		else
			if existingImage then
				existingImage:Destroy()
			end
			keyLabel.Text = buttonTextString or ""
		end

	end

	updateUIFromPrompt()

	if inputType == Enum.ProximityPromptInputType.Touch or prompt.ClickablePrompt then
		local buttonDown = false

		interactButton.InputBegan:Connect(function(input)
			if
				(
					input.UserInputType == Enum.UserInputType.Touch
						or input.UserInputType == Enum.UserInputType.MouseButton1
				) and input.UserInputState ~= Enum.UserInputState.Change
			then
				prompt:InputHoldBegin()
				buttonDown = true
			end
		end)
		interactButton.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				if buttonDown then
					buttonDown = false
					prompt:InputHoldEnd()
				end
			end
		end)

		promptUI.Active = true
	end

	-- ------ PROGRESO DE HOLD (Barra de “progreso”) ------
	progressBar.Size = UDim2.new(1, 0, 0, 0)

	local tweenInfoHold = TweenInfo.new(
		prompt.HoldDuration,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.Out
	)

	local holdTween
	local function startHoldTween()
		if progressBar then
			progressBar.Size = UDim2.new(1, 0, 0, 0)
			holdTween = TweenService:Create(
				progressBar,
				tweenInfoHold,
				{ Size = UDim2.new(1, 0, 1, 0) }
			)
			holdTween:Play()
		end
	end

	local function cancelHoldTween()
		if holdTween then
			holdTween:Cancel()
			holdTween = nil
		end

		if progressBar then
			progressBar.Size = UDim2.new(1, 0, 0, 0)
		end
	end

	-- ------ CONEXIONES A EVENTOS DEL PROMPT ------
	local connections = {}

	if prompt.HoldDuration > 0 then
		table.insert(connections, prompt.PromptButtonHoldBegan:Connect(function()
			for _, tween in ipairs({}) do
				-- Si tuvieras animaciones extra (p. ej. fade‐in), las reproducirías aquí
			end
			startHoldTween()
		end))

		table.insert(connections, prompt.PromptButtonHoldEnded:Connect(function()
			cancelHoldTween()
			for _, tween in ipairs({}) do
				-- Animaciones de “hold ended” si fuera necesario
			end
		end))
	else
		barFrame.Visible = false
	end

	table.insert(connections, prompt.Triggered:Connect(function()
		-- Opcional: animar algo en la UI para “fade out”
		for _, tween in ipairs({}) do
			-- tween:Play()
		end
	end))

	table.insert(connections, prompt.TriggerEnded:Connect(function()
		-- Opcional: animar algo para “fade in”
		for _, tween in ipairs({}) do
			-- tween:Play()
		end
	end))

	table.insert(connections, prompt.Changed:Connect(function()
		updateUIFromPrompt()
	end))

	-- ------ FUNCION DE LIMPIEZA ------
	local function cleanup()
		for _, conn in ipairs(connections) do
			if conn and conn.Disconnect then
				conn:Disconnect()
			end
		end
		table.clear(connections)

		cancelHoldTween()

		if promptUI then
			promptUI:Destroy()
		end
	end

	return cleanup
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style == Enum.ProximityPromptStyle.Default then
		return
	end
	
	local cleanupFunc = createCustomPrompt(prompt, inputType)
	prompt.PromptHidden:Wait()
	cleanupFunc()
end)
