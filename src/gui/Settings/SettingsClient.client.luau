local INITIAL_SETTINGS = {
	Music = true,           
	UISounds = true,        
	BrightnessCfg = 5.29,     
	ColorCorrection = true,     
	SunRays = true,         
	GlobalShadows = true,
	Bloom = true,         
	Blur = false,         
	BlurCfg = 0,          
	ColorCorrectionBrightness = 0,   
	ColorCorrectionContrast = 0.15,     
	ColorCorrectionSaturation = -0.1,  
	DepthOfField = true,  
	DepthOfFieldFarIntensity = 0.237,      
	DepthOfFieldFocusDistance = 147.36,    
	DepthOfFieldInFocusRadius = 0,    
	DepthOfFieldNearIntensity = 0,
	FOV = 70, -- Default camera FOV
	WinterMode = false, -- winter enabled by default
	PMXBIKESTAND = false,        -- Bike stand toggle
	ShowLocationNames = true,
	ShowUI = true,
	RagdollEnabled = false
}

-- ==================================================

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local settingsGui = script.Parent
local mainFrame = settingsGui:WaitForChild("Main")
local container = mainFrame:WaitForChild("Container")
local closeButton = mainFrame:WaitForChild("CloseButton")
local uiScale = mainFrame:WaitForChild("UIScale")
local resetButton    = mainFrame:WaitForChild("ResetButton")   -- assuming it exists

local closeButtonScale = closeButton:FindFirstChild("UIScale")
if not closeButtonScale then
	closeButtonScale = Instance.new("UIScale")
	closeButtonScale.Scale = 1
	closeButtonScale.Parent = closeButton
end

local isOpen = false
local isAnimating = false

local localSettings = {}
for key, value in pairs(INITIAL_SETTINGS) do
	localSettings[key] = value
end

local TOGGLE_SETTINGS = {
	enabled = {
		barColor = Color3.fromRGB(139, 255, 131),
		circlePosition = UDim2.new(0.5, 0, 0.192, 0)
	},
	disabled = {
		barColor = Color3.fromRGB(255, 71, 71),
		circlePosition = UDim2.new(0, 0, 0.192, 0)
	}
}

local function ToggleLocations(state)
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BillboardGui") and obj.Name == "Locations" then
			obj.Enabled = state
		end
	end
end

workspace.DescendantAdded:Connect(function(obj)
	if obj:IsA("BillboardGui") and obj.Name == "Locations" then
		obj.Enabled = localSettings.ShowLocationNames
	end
end)

local hiddenFrames = {}

local EXCLUDED_GUINAMES = {
	["TouchGui"] = true,
	["RobloxGui"] = true,
	["Chat"] = true,
	["MobileSprint"] = true,
	["Screen"] = true,
}

-- List every frame you want to survive the ShowUI toggle here,
-- as a path of names from PlayerGui downward.
local KEEP_VISIBLE_PATHS = {
	{"TopbarStandard", "Holders", "Left", "Settings"},
	{"Interface", "MobileSupport"},
}

-- Resolves each path into the actual Instance, if it currently exists
local function resolveKeepFrames()
	local pGui = player:FindFirstChild("PlayerGui")
	if not pGui then return {} end

	local frames = {}
	for _, path in ipairs(KEEP_VISIBLE_PATHS) do
		local current = pGui
		for _, name in ipairs(path) do
			current = current and current:FindFirstChild(name)
		end
		if current then
			table.insert(frames, current)
		end
	end
	return frames
end

-- Returns true if `inst` is one of the kept frames, or an ancestor of one
local function isKeptOrAncestor(inst, keepFrames)
	for _, keep in ipairs(keepFrames) do
		if inst == keep or keep:IsDescendantOf(inst) then
			return true, (inst == keep)
		end
	end
	return false, false
end

-- Recursively hides children of `container`, except kept frames and their ancestors
local function hideExcept(container, keepFrames)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") then
			local protected, isExact = isKeptOrAncestor(child, keepFrames)
			if protected then
				if not isExact then
					-- ancestor folder of a kept frame — recurse to hide siblings inside it
					hideExcept(child, keepFrames)
				end
				-- if isExact, leave it alone entirely
			else
				if child.Visible then
					hiddenFrames[child] = true
					child.Visible = false
				end
			end
		end
	end
end

local function updateUIVisibility()
	local pGui = player:FindFirstChild("PlayerGui")
	if not pGui then return end

	if localSettings.ShowUI then
		for frame in pairs(hiddenFrames) do
			frame.Visible = true
		end
		hiddenFrames = {}
	else
		local keepFrames = resolveKeepFrames()

		for _, gui in ipairs(pGui:GetChildren()) do
			if gui:IsA("ScreenGui") and gui ~= settingsGui and gui.Enabled and not EXCLUDED_GUINAMES[gui.Name] then
				local containsKept = false
				for _, keep in ipairs(keepFrames) do
					if keep:IsDescendantOf(gui) then
						containsKept = true
						break
					end
				end

				if containsKept then
					hideExcept(gui, keepFrames)
				else
					for _, child in ipairs(gui:GetChildren()) do
						if child:IsA("GuiObject") and child.Visible then
							hiddenFrames[child] = true
							child.Visible = false
						end
					end
				end
			end
		end
	end
end

-- Handle new ScreenGuis added during gameplay
local pGui = player:FindFirstChild("PlayerGui")
if pGui then
	pGui.ChildAdded:Connect(function(child)
		if child:IsA("ScreenGui") and child ~= settingsGui and not EXCLUDED_GUINAMES[child.Name] then
			if not localSettings.ShowUI and child.Enabled then
				hiddenGuis[child] = true
				child.Enabled = false
			end
		end
	end)
	pGui.ChildRemoved:Connect(function(child)
		hiddenGuis[child] = nil
	end)
end

local UI_TWEEN_INFO = TweenInfo.new(
	0.3,
	Enum.EasingStyle.Quad,
	Enum.EasingDirection.Out
)

local SETTINGS_TWEEN_INFO = TweenInfo.new(
	2.0,
	Enum.EasingStyle.Quart,
	Enum.EasingDirection.Out
)

local TEXTBOX_CONFIGS = {
	BrightnessCfg = {
		min = 0,
		max = 10,
		applyTo = function(value)
			local brightnessTween = TweenService:Create(Lighting, SETTINGS_TWEEN_INFO, {
				Brightness = value
			})
			brightnessTween:Play()
		end
	},
	BlurCfg = {
		min = 1,
		max = 50,
		applyTo = function(value)
			local blur = Lighting:FindFirstChild("BlurEffect")
			if blur then
				local tween = TweenService:Create(blur, SETTINGS_TWEEN_INFO, {
					Size = value
				})
				tween:Play()
			end
		end
	},
	ColorCorrectionBrightness = {
		min = -1,
		max = 1,
		applyTo = function(value)
			local colorCorrection = Lighting:FindFirstChild("ColorCorrection")
			if colorCorrection then
				local tween = TweenService:Create(colorCorrection, SETTINGS_TWEEN_INFO, {
					Brightness = value
				})
				tween:Play()
			end
		end
	},
	ColorCorrectionContrast = {
		min = -1,
		max = 1,
		applyTo = function(value)
			local colorCorrection = Lighting:FindFirstChild("ColorCorrection")
			if colorCorrection then
				local tween = TweenService:Create(colorCorrection, SETTINGS_TWEEN_INFO, {
					Contrast = value
				})
				tween:Play()
			end
		end
	},
	ColorCorrectionSaturation = {
		min = -1,
		max = 1,
		applyTo = function(value)
			local colorCorrection = Lighting:FindFirstChild("ColorCorrection")
			if colorCorrection then
				local tween = TweenService:Create(colorCorrection, SETTINGS_TWEEN_INFO, {
					Saturation = value
				})
				tween:Play()
			end
		end
	},
	DepthOfFieldFarIntensity = {
		min = 0,
		max = 1,
		applyTo = function(value)
			local depthOfField = Lighting:FindFirstChild("DepthOfFieldEffect")
			if depthOfField then
				local tween = TweenService:Create(depthOfField, SETTINGS_TWEEN_INFO, {
					FarIntensity = value
				})
				tween:Play()
			end
		end
	},
	DepthOfFieldFocusDistance = {
		min = 0,
		max = 200,
		applyTo = function(value)
			local depthOfField = Lighting:FindFirstChild("DepthOfFieldEffect")
			if depthOfField then
				local tween = TweenService:Create(depthOfField, SETTINGS_TWEEN_INFO, {
					FocusDistance = value
				})
				tween:Play()
			end
		end
	},
	DepthOfFieldInFocusRadius = {
		min = 0,
		max = 50,
		applyTo = function(value)
			local depthOfField = Lighting:FindFirstChild("DepthOfFieldEffect")
			if depthOfField then
				local tween = TweenService:Create(depthOfField, SETTINGS_TWEEN_INFO, {
					InFocusRadius = value
				})
				tween:Play()
			end
		end
	},
	DepthOfFieldNearIntensity = {
		min = 0,
		max = 1,
		applyTo = function(value)
			local depthOfField = Lighting:FindFirstChild("DepthOfFieldEffect")
			if depthOfField then
				local tween = TweenService:Create(depthOfField, SETTINGS_TWEEN_INFO, {
					NearIntensity = value
				})
				tween:Play()
			end
		end
	},
	FOV = {
		min = 30,
		max = 120,
		applyTo = function(value)
			local cam = workspace.CurrentCamera
			if cam then
				local tween = TweenService:Create(cam, SETTINGS_TWEEN_INFO, {
					FieldOfView = value
				})
				tween:Play()
			end
		end
	}
}

-- ────────────────────────────────────────────────
-- Bike stand management
-- ────────────────────────────────────────────────

local function updateBikeStands()
	local visible = localSettings.PMXBIKESTAND

	for _, part in ipairs(workspace:GetDescendants()) do
		if part.Name == "PMXBIKESTAND" and part:IsA("BasePart") then
			part.Transparency = visible and 0 or 1
			part.CanCollide   = visible
		end
	end
end

-- Initial apply
updateBikeStands()

-- Handle newly added stands
workspace.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "PMXBIKESTAND" and descendant:IsA("BasePart") then
		descendant.Transparency = localSettings.PMXBIKESTAND and 0 or 1
		descendant.CanCollide   = localSettings.PMXBIKESTAND
	end
end)

-- ────────────────────────────────────────────────
-- Ragdoll management
-- ────────────────────────────────────────────────

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function updateRagdollState()
	local ragdollEnabled = ReplicatedStorage:FindFirstChild("RagdollEnabled")
	if ragdollEnabled then
		ragdollEnabled.Value = localSettings.RagdollEnabled
	end

	local fallingScript = workspace:FindFirstChild("Falling", true)
	if fallingScript and fallingScript:IsA("LocalScript") then
		fallingScript.Enabled = localSettings.RagdollEnabled
	end
end

local function onRagdollCharacterAdded(character)
	task.wait(0.1)
	local fallingScript = workspace:FindFirstChild("Falling", true)
	if fallingScript and fallingScript:IsA("LocalScript") then
		fallingScript.Enabled = localSettings.RagdollEnabled
	end
end

player.CharacterAdded:Connect(onRagdollCharacterAdded)

if player.Character then
	onRagdollCharacterAdded(player.Character)
end

-- Apply WinterMode grass color
local function applyGrassColor()
	local grassColor = localSettings.WinterMode and Color3.fromRGB(165, 165, 164) or Color3.fromRGB(140, 123, 102)
	if workspace:FindFirstChild("Terrain") then
		workspace.Terrain:SetMaterialColor(Enum.Material.Grass, grassColor)
	end
end

local function applySettings()
	if SoundService:FindFirstChild("Music") then
		local targetVolume = localSettings.Music and 0.5 or 0
		local musicTween = TweenService:Create(SoundService.Music, SETTINGS_TWEEN_INFO, {
			Volume = targetVolume
		})
		musicTween:Play()
	end

	if SoundService:FindFirstChild("UI") then
		local targetVolume = localSettings.UISounds and 0.5 or 0
		for _, sound in pairs(SoundService.UI:GetChildren()) do
			if sound:IsA("Sound") then
				local soundTween = TweenService:Create(sound, SETTINGS_TWEEN_INFO, {
					Volume = targetVolume
				})
				soundTween:Play()
			end
		end
	end

	local brightnessTween = TweenService:Create(Lighting, SETTINGS_TWEEN_INFO, {
		Brightness = localSettings.BrightnessCfg
	})
	brightnessTween:Play()

	local colorCorrection = Lighting:FindFirstChild("ColorCorrection")
	if colorCorrection then
		colorCorrection.Enabled = localSettings.ColorCorrection

		local ccTween = TweenService:Create(colorCorrection, SETTINGS_TWEEN_INFO, {
			Brightness = localSettings.ColorCorrectionBrightness,
			Contrast = localSettings.ColorCorrectionContrast,
			Saturation = localSettings.ColorCorrectionSaturation
		})
		ccTween:Play()
	end

	local sunRaysEffect = Lighting:FindFirstChild("SunRaysEffect")
	if sunRaysEffect then
		sunRaysEffect.Enabled = localSettings.SunRays
	end

	Lighting.GlobalShadows = localSettings.GlobalShadows

	local bloom = Lighting:FindFirstChild("BloomEffect")
	if bloom then
		bloom.Enabled = localSettings.Bloom
	end

	local blur = Lighting:FindFirstChild("BlurEffect")
	if blur then
		blur.Enabled = localSettings.Blur
		local blurTween = TweenService:Create(blur, SETTINGS_TWEEN_INFO, {
			Size = localSettings.BlurCfg
		})
		blurTween:Play()
	end

	local depthOfField = Lighting:FindFirstChild("DepthOfFieldEffect")
	if depthOfField then
		depthOfField.Enabled = localSettings.DepthOfField

		local dofTween = TweenService:Create(depthOfField, SETTINGS_TWEEN_INFO, {
			FarIntensity = localSettings.DepthOfFieldFarIntensity,
			FocusDistance = localSettings.DepthOfFieldFocusDistance,
			InFocusRadius = localSettings.DepthOfFieldInFocusRadius,
			NearIntensity = localSettings.DepthOfFieldNearIntensity
		})
		dofTween:Play()
	end

	-- Apply grass color based on WinterMode
	applyGrassColor()
end

ToggleLocations(localSettings.ShowLocationNames)

local cam = workspace.CurrentCamera
if cam then
	local fovTween = TweenService:Create(cam, SETTINGS_TWEEN_INFO, {
		FieldOfView = localSettings.FOV
	})
	fovTween:Play()
end

local function updateToggleVisual(frame, enabled, animate)
	local statusFrame = frame:FindFirstChild("StatusFrame")
	if not statusFrame then return end

	local bar = statusFrame:FindFirstChild("Bar")
	local circle = statusFrame:FindFirstChild("Circle")

	if not bar or not circle then return end

	local settings = enabled and TOGGLE_SETTINGS.enabled or TOGGLE_SETTINGS.disabled

	if animate then
		local barTween = TweenService:Create(bar, UI_TWEEN_INFO, {
			BackgroundColor3 = settings.barColor
		})

		local circleTween = TweenService:Create(circle, UI_TWEEN_INFO, {
			Position = settings.circlePosition
		})

		barTween:Play()
		circleTween:Play()
	else
		bar.BackgroundColor3 = settings.barColor
		circle.Position = settings.circlePosition
	end
end

local function setupTextBoxSetting(frame, settingName)
	local statusFrame = frame:FindFirstChild("StatusFrame")
	if not statusFrame then return end

	local textBox = statusFrame:FindFirstChild("TextBox")
	if not textBox then return end

	local config = TEXTBOX_CONFIGS[settingName]
	if not config then return end

	textBox.Text = tostring(localSettings[settingName])

	textBox.FocusLost:Connect(function(enterPressed)
		local input = textBox.Text
		local number = tonumber(input)

		if number then
			number = math.clamp(number, config.min, config.max)
			localSettings[settingName] = number
			textBox.Text = tostring(number)

			config.applyTo(number)
		else
			textBox.Text = tostring(localSettings[settingName])
		end
	end)
end

local function initializeSettings()
	for _, frame in ipairs(container:GetChildren()) do
		if not frame:IsA("Frame") then continue end

		local name = frame.Name

		if TEXTBOX_CONFIGS[name] then
			setupTextBoxSetting(frame, name)
			continue
		end

		if localSettings[name] ~= nil and type(localSettings[name]) == "boolean" then
			updateToggleVisual(frame, localSettings[name], false)

			local status = frame:FindFirstChild("StatusFrame")
			if not status then continue end

			local button = status:FindFirstChild("Button")
			if not button then continue end

			button.MouseButton1Click:Connect(function()
				localSettings[name] = not localSettings[name]
				updateToggleVisual(frame, localSettings[name], true)

				if name == "PMXBIKESTAND" then
					updateBikeStands()
					
				elseif name == "ShowLocationNames" then
					ToggleLocations(localSettings.ShowLocationNames)
					
				elseif name == "ShowUI" then
					updateUIVisibility()

				elseif name == "RagdollEnabled" then
					updateRagdollState()

				else
					applySettings()
				end
			end)
		end
	end
end

initializeSettings()
applySettings()
updateUIVisibility()
updateRagdollState()

-- (The rest of your UI open/close code remains unchanged)
local function openSettings()
	if isAnimating then return end
	isAnimating = true
	isOpen = true

	mainFrame.Visible = true
	mainFrame.BackgroundTransparency = 1
	uiScale.Scale = 0.1

	local tweenInfo = TweenInfo.new(
		0.6,
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)

	local scaleTween1 = TweenService:Create(uiScale, tweenInfo, { Scale = 1.1 })
	local scaleTween2 = TweenService:Create(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })

	scaleTween1:Play()

	scaleTween1.Completed:Connect(function()
		scaleTween2:Play()
		scaleTween2.Completed:Connect(function()
			isAnimating = false
		end)
	end)
end

local function closeSettings()
	if isAnimating then return end
	isAnimating = true
	isOpen = false

	local tweenInfo = TweenInfo.new(
		0.4,
		Enum.EasingStyle.Back,
		Enum.EasingDirection.In
	)

	local scaleTween = TweenService:Create(uiScale, tweenInfo, { Scale = 0.1 })

	scaleTween:Play()

	scaleTween.Completed:Connect(function()
		mainFrame.Visible = false
		uiScale.Scale = 1
		isAnimating = false
	end)
end

local function toggleSettings()
	if isOpen then
		closeSettings()
	else
		openSettings()
	end
end

local function createButtonHoverEffect(button, buttonScale)
	local hoverTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	button.MouseEnter:Connect(function()
		local hoverTween = TweenService:Create(buttonScale, hoverTweenInfo, { Scale = 1.1 })
		hoverTween:Play()
	end)

	button.MouseLeave:Connect(function()
		local leaveTween = TweenService:Create(buttonScale, hoverTweenInfo, { Scale = 1 })
		leaveTween:Play()
	end)
end

createButtonHoverEffect(closeButton, closeButtonScale)


closeButton.MouseButton1Click:Connect(closeSettings)

mainFrame.Visible = false
uiScale.Scale = 1
isOpen = false
isAnimating = false

-- RESET BUTTON LOGIC (added)
-- ➜ Get reset button
local resetButton = mainFrame:WaitForChild("ResetButton")

-- ➜ Reset all settings to initial values
resetButton.MouseButton1Click:Connect(function()

	-- Reset the values inside localSettings
	for key, value in pairs(INITIAL_SETTINGS) do
		localSettings[key] = value
	end

	-- Reset UI for toggles + textboxes
	for _, frame in pairs(container:GetChildren()) do
		if frame:IsA("Frame") then
			local settingName = frame.Name

			-- Toggle type
			if type(INITIAL_SETTINGS[settingName]) == "boolean" then
				updateToggleVisual(frame, INITIAL_SETTINGS[settingName], false)
			end

			-- Textbox number type
			if TEXTBOX_CONFIGS[settingName] then
				local statusFrame = frame:FindFirstChild("StatusFrame")
				local textBox = statusFrame and statusFrame:FindFirstChild("TextBox")
				if textBox then
					textBox.Text = tostring(INITIAL_SETTINGS[settingName])
				end
			end
		end
	end

	updateBikeStands()   -- Important: reset bike stands too-- Reapply all default values visually (Lighting, Sound, Grass, FOV, etc)
	applySettings()
	updateUIVisibility()
	updateRagdollState()
end)

