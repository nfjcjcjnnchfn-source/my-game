local players = game:GetService("Players")
local soundservice = game:GetService("SoundService")
local lighting = game:GetService("Lighting")
local tweenservice = game:GetService("TweenService")
local replicatedstorage = game:GetService("ReplicatedStorage")

local player = players.LocalPlayer
local gui = script.Parent

local root = gui:WaitForChild("Root")
local window = root:WaitForChild("Window")
local mainframe = window:WaitForChild("MainFrame")
local list = mainframe:WaitForChild("SettingsList")
local closebutton = window:WaitForChild("CloseButton")
local searchbar = window:WaitForChild("SearchBar")
local searchbox = searchbar:WaitForChild("SearchBox")

local closeevent = gui:FindFirstChild("CloseFromSettings")
if not closeevent then
	closeevent = Instance.new("BindableEvent")
	closeevent.Name = "CloseFromSettings"
	closeevent.Parent = gui
end

local defaults = {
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
	FOV = 70,
	WinterMode = false,
	PMXBIKESTAND = false,
	ShowLocationNames = true,
	ShowUI = true,
	RagdollEnabled = false,
}

local types = {
	Music = "toggle",
	UISounds = "toggle",
	ColorCorrection = "toggle",
	SunRays = "toggle",
	GlobalShadows = "toggle",
	Bloom = "toggle",
	Blur = "toggle",
	DepthOfField = "toggle",
	WinterMode = "toggle",
	PMXBIKESTAND = "toggle",
	ShowLocationNames = "toggle",
	ShowUI = "toggle",
	RagdollEnabled = "toggle",

	BrightnessCfg = "amount",
	BlurCfg = "amount",
	ColorCorrectionBrightness = "amount",
	ColorCorrectionContrast = "amount",
	ColorCorrectionSaturation = "amount",
	DepthOfFieldFarIntensity = "amount",
	DepthOfFieldFocusDistance = "amount",
	DepthOfFieldInFocusRadius = "amount",
	DepthOfFieldNearIntensity = "amount",
	FOV = "amount",
}

local limits = {
	BrightnessCfg = {0, 10},
	BlurCfg = {1, 50},
	ColorCorrectionBrightness = {-1, 1},
	ColorCorrectionContrast = {-1, 1},
	ColorCorrectionSaturation = {-1, 1},
	DepthOfFieldFarIntensity = {0, 1},
	DepthOfFieldFocusDistance = {0, 200},
	DepthOfFieldInFocusRadius = {0, 50},
	DepthOfFieldNearIntensity = {0, 1},
	FOV = {30, 120},
}

local values = {}
local items = {}
local hiddenframes = {}

local settinginfo = TweenInfo.new(2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

for key, value in pairs(defaults) do
	values[key] = value
end

local excluded = {
	TouchGui = true,
	RobloxGui = true,
	Chat = true,
	MobileSprint = true,
	Screen = true,
	Settings = true,
}

local keeppaths = {
	{"TopbarStandard", "Holders", "Left", "Settings"},
	{"Interface", "MobileSupport"},
}

local function clean(text)
	text = tostring(text or "")
	text = string.lower(text)
	text = string.gsub(text, ":", "")
	text = string.gsub(text, "_", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return text
end

local function tween(object, props)
	if not object then
		return
	end

	local t = tweenservice:Create(object, settinginfo, props)
	t:Play()
	return t
end

local function geteffect(name, class)
	local found = lighting:FindFirstChild(name)

	if not found and class then
		found = Instance.new(class)
		found.Name = name
		found.Parent = lighting
	end

	return found
end

local function getparts(item)
	local container = item:FindFirstChild("ButtonContainer")
	local button = container and container:FindFirstChild("SettingButton")
	local on = button and button:FindFirstChild("ToggleOn")
	local off = button and button:FindFirstChild("ToggleOff")
	local amount = button and button:FindFirstChild("AmountButton")
	local box = amount and amount:FindFirstChild("AmountBox")
	local label = button and button:FindFirstChild("SettingLabel")

	return container, button, on, off, amount, box, label
end

local function checkinput(text, key)
	text = tostring(text or "")
	text = string.sub(text, 1, 30)
	text = string.gsub(text, ",", ".")

	local result = ""
	local hasdot = false
	local hasminus = false

	for i = 1, #text do
		local char = string.sub(text, i, i)

		if string.match(char, "%d") then
			result ..= char
		elseif char == "." and not hasdot then
			hasdot = true
			result ..= char
		elseif char == "-" and i == 1 and not hasminus then
			local range = limits[key]

			if range and range[1] < 0 then
				hasminus = true
				result ..= char
			end
		end
	end

	if result == "." then
		result = "0."
	elseif result == "-." then
		result = "-0."
	end

	return result
end

local function clampvalue(key, text)
	local value = tonumber(text)

	if not value then
		return values[key]
	end

	local range = limits[key]
	if range then
		value = math.clamp(value, range[1], range[2])
	end

	return value
end

local function setvisual(key)
	local item = items[key]
	if not item then
		return
	end

	local container, button, on, off, amount, box = getparts(item)
	local kind = types[key]
	local value = values[key]

	if kind == "toggle" then
		if on then
			on.Visible = value == true
		end

		if off then
			off.Visible = value ~= true
		end

		if amount then
			amount.Visible = false
		end
	else
		if on then
			on.Visible = false
		end

		if off then
			off.Visible = false
		end

		if amount then
			amount.Visible = true
		end

		if box then
			box.Text = tostring(value)
		end
	end

	item:SetAttribute("CurrentValue", value)
end

local function setlocations(state)
	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("BillboardGui") and object.Name == "Locations" then
			object.Enabled = state
		end
	end
end

local function setbikestands()
	local state = values.PMXBIKESTAND

	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("BasePart") and object.Name == "PMXBIKESTAND" then
			object.Transparency = state and 0 or 1
			object.CanCollide = state
		end
	end
end

local function setgrass()
	local color = values.WinterMode and Color3.fromRGB(165, 165, 164) or Color3.fromRGB(140, 123, 102)

	if workspace:FindFirstChild("Terrain") then
		workspace.Terrain:SetMaterialColor(Enum.Material.Grass, color)
	end
end

local function setragdoll()
	local enabled = replicatedstorage:FindFirstChild("RagdollEnabled")

	if enabled and enabled:IsA("BoolValue") then
		enabled.Value = values.RagdollEnabled
	end

	local falling = workspace:FindFirstChild("Falling", true)

	if falling and falling:IsA("LocalScript") then
		falling.Enabled = values.RagdollEnabled
	end
end

local function setsounds()
	local music = soundservice:FindFirstChild("Music")

	if music and music:IsA("Sound") then
		tween(music, {
			Volume = values.Music and 0.5 or 0,
		})
	end

	local ui = soundservice:FindFirstChild("UI")

	if ui then
		for _, sound in ipairs(ui:GetChildren()) do
			if sound:IsA("Sound") then
				tween(sound, {
					Volume = values.UISounds and 0.5 or 0,
				})
			end
		end
	end
end

local function setlighting()
	tween(lighting, {
		Brightness = values.BrightnessCfg,
	})

	local colorcorrection = geteffect("ColorCorrection", "ColorCorrectionEffect")

	if colorcorrection then
		colorcorrection.Enabled = values.ColorCorrection

		tween(colorcorrection, {
			Brightness = values.ColorCorrectionBrightness,
			Contrast = values.ColorCorrectionContrast,
			Saturation = values.ColorCorrectionSaturation,
		})
	end

	local sunrays = geteffect("SunRaysEffect", "SunRaysEffect")

	if sunrays then
		sunrays.Enabled = values.SunRays
	end

	lighting.GlobalShadows = values.GlobalShadows

	local bloom = geteffect("BloomEffect", "BloomEffect")

	if bloom then
		bloom.Enabled = values.Bloom
	end

	local blur = geteffect("BlurEffect", "BlurEffect")

	if blur then
		blur.Enabled = values.Blur

		tween(blur, {
			Size = values.BlurCfg,
		})
	end

	local depth = geteffect("DepthOfFieldEffect", "DepthOfFieldEffect")

	if depth then
		depth.Enabled = values.DepthOfField

		tween(depth, {
			FarIntensity = values.DepthOfFieldFarIntensity,
			FocusDistance = values.DepthOfFieldFocusDistance,
			InFocusRadius = values.DepthOfFieldInFocusRadius,
			NearIntensity = values.DepthOfFieldNearIntensity,
		})
	end

	local camera = workspace.CurrentCamera

	if camera then
		tween(camera, {
			FieldOfView = values.FOV,
		})
	end

	setgrass()
end

local function getkept()
	local playergui = player:FindFirstChild("PlayerGui")
	if not playergui then
		return {}
	end

	local kept = {}

	for _, path in ipairs(keeppaths) do
		local current = playergui

		for _, name in ipairs(path) do
			current = current and current:FindFirstChild(name)
		end

		if current then
			table.insert(kept, current)
		end
	end

	return kept
end

local function iskept(object, kept)
	for _, keep in ipairs(kept) do
		if object == keep or keep:IsDescendantOf(object) then
			return true, object == keep
		end
	end

	return false, false
end

local function hideexcept(container, kept)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") then
			local protected, exact = iskept(child, kept)

			if protected then
				if not exact then
					hideexcept(child, kept)
				end
			elseif child.Visible then
				hiddenframes[child] = true
				child.Visible = false
			end
		end
	end
end

local function restoreui()
	for frame in pairs(hiddenframes) do
		if frame and frame.Parent then
			frame.Visible = true
		end
	end

	hiddenframes = {}
end

local function hideui()
	local playergui = player:FindFirstChild("PlayerGui")
	if not playergui then
		return
	end

	local kept = getkept()

	for _, screen in ipairs(playergui:GetChildren()) do
		if screen:IsA("ScreenGui") and screen ~= gui and screen.Enabled and not excluded[screen.Name] then
			local contains = false

			for _, keep in ipairs(kept) do
				if keep:IsDescendantOf(screen) then
					contains = true
					break
				end
			end

			if contains then
				hideexcept(screen, kept)
			else
				for _, child in ipairs(screen:GetChildren()) do
					if child:IsA("GuiObject") and child.Visible then
						hiddenframes[child] = true
						child.Visible = false
					end
				end
			end
		end
	end
end

local function setui()
	if values.ShowUI then
		restoreui()
	else
		hideui()
	end
end

local function apply(key)
	if key == "Music" or key == "UISounds" then
		setsounds()
	elseif key == "PMXBIKESTAND" then
		setbikestands()
	elseif key == "ShowLocationNames" then
		setlocations(values.ShowLocationNames)
	elseif key == "ShowUI" then
		setui()
	elseif key == "RagdollEnabled" then
		setragdoll()
	elseif key == "WinterMode" then
		setgrass()
	else
		setlighting()
	end
end

local function applyall()
	setsounds()
	setlighting()
	setbikestands()
	setlocations(values.ShowLocationNames)
	setragdoll()
end

local function filter()
	local query = clean(searchbox.Text)

	for _, item in ipairs(list:GetChildren()) do
		if item:IsA("Frame") then
			local text = item:GetAttribute("SearchText")

			if typeof(text) ~= "string" or text == "" then
				local key = item:GetAttribute("SettingKey") or item.Name
				local container, button, on, off, amount, box, label = getparts(item)
				text = clean((label and label.Text or item.Name) .. " " .. key)
				item:SetAttribute("SearchText", text)
			end

			item.Visible = query == "" or string.find(text, query, 1, true) ~= nil
		end
	end
end

local function connectbox(box, key)
	local changing = false

	box.ClearTextOnFocus = false

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if changing then
			return
		end

		changing = true

		local fixed = checkinput(box.Text, key)

		if fixed ~= box.Text then
			box.Text = fixed
			box.CursorPosition = #box.Text + 1
		end

		changing = false
	end)

	box.FocusLost:Connect(function()
		local fixed = checkinput(box.Text, key)
		local value = clampvalue(key, fixed)

		values[key] = value
		box.Text = tostring(value)

		setvisual(key)
		apply(key)
	end)
end

local function connectitem(item)
	local key = item:GetAttribute("SettingKey")

	if typeof(key) ~= "string" or key == "" then
		key = item.Name
	end

	if defaults[key] == nil then
		return
	end

	items[key] = item

	local container, button, on, off, amount, box, label = getparts(item)

	if not button then
		return
	end

	button.AutoButtonColor = false
	button:SetAttribute("SettingKey", key)

	if label then
		item:SetAttribute("DisplayName", label.Text)
		item:SetAttribute("SearchText", clean(label.Text .. " " .. key))
	end

	if types[key] == "toggle" then
		if on then
			on.AutoButtonColor = false

			on.MouseButton1Click:Connect(function()
				values[key] = false
				setvisual(key)
				apply(key)
			end)
		end

		if off then
			off.AutoButtonColor = false

			off.MouseButton1Click:Connect(function()
				values[key] = true
				setvisual(key)
				apply(key)
			end)
		end

		button.MouseButton1Click:Connect(function()
			values[key] = not values[key]
			setvisual(key)
			apply(key)
		end)
	else
		if amount then
			amount.AutoButtonColor = false

			amount.MouseButton1Click:Connect(function()
				if box then
					box:CaptureFocus()
				end
			end)
		end

		if box then
			connectbox(box, key)
		end
	end

	setvisual(key)
end

local function reset()
	restoreui()

	for key, value in pairs(defaults) do
		values[key] = value
		setvisual(key)
	end

	applyall()
end

local function close()
	root.Visible = false
	closeevent:Fire()
end

for _, item in ipairs(list:GetChildren()) do
	if item:IsA("Frame") then
		connectitem(item)
	end
end

local resetbutton = window:FindFirstChild("ResetButton", true)

if resetbutton and resetbutton:IsA("GuiButton") then
	resetbutton.MouseButton1Click:Connect(reset)
end

workspace.DescendantAdded:Connect(function(object)
	if object:IsA("BillboardGui") and object.Name == "Locations" then
		object.Enabled = values.ShowLocationNames
	elseif object:IsA("BasePart") and object.Name == "PMXBIKESTAND" then
		object.Transparency = values.PMXBIKESTAND and 0 or 1
		object.CanCollide = values.PMXBIKESTAND
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.1)
	setragdoll()
end)

searchbox:GetPropertyChangedSignal("Text"):Connect(filter)

closebutton.MouseButton1Click:Connect(close)
closebutton.Activated:Connect(close)

gui.Enabled = true
root.Visible = false

filter()
applyall()