local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local LOAD_TIME = 23
local DATA_EXTRA_WAIT = 10
local SAFETY_EXTRA_TIME = 15
local FADE_TIME = 0.5
local BLUR_IN_TIME = 0.35
local BLUR_SIZE = 26

local ASSET_FOLDER_PATH = { "Assets", "UI", "LoadingScreen" }
local SPINNER_INSTANCE_NAME = "Spinner"
local TEXT_INSTANCE_NAME = "Loading"
local TEMPLATE_TIMEOUT = 8

local SPINNER_POSITION = UDim2.fromScale(0.5, 0.5)
local FALLBACK_IMAGE_ID = "rbxassetid://17119859025"
local FALLBACK_SPINNER_SIZE = UDim2.fromScale(0.14, 0.14)
local SPINNER_MIN_PIXELS = Vector2.new(72, 72)
local SPINNER_MAX_PIXELS = Vector2.new(230, 230)

local TEXT_GAP_PIXELS = 14
local TEXT_FALLBACK_SIZE = UDim2.fromScale(0.122, 0.048)
local TEXT_BASE = "Loading"
local DOT_STEP = 0.25
local DOT_STATES = { "", ".", "..", "..." }

local SPIN_BASE = 3
local SPIN_MIN = 2
local SPIN_MAX = 5
local SPIN_CHANGE_MIN = 0.45
local SPIN_CHANGE_MAX = 1.6
local SPIN_SMOOTH = 2.5

local GUARD_INTERVAL = 0.2
local GUI_NAME = "Loading_Gui"
local BLUR_NAME = "LoadingScreen_Blur"
local ACTION_NAME = "LoadingScreen_Freeze"
local ACTION_PRIORITY = Enum.ContextActionPriority.High.Value + 100
local MAIN_GUI_NAME = "Main_Gui"
local MUSIC_FOLDER_NAME = "LocalSoundStorage"
local MUSIC_SOUND_NAME = "Music_Sound"
local GATE_ATTRIBUTE = "LoadingActive"
local DONE_ATTRIBUTE = "LoadingDone"
local CORE_TYPES = { "Backpack", "Chat", "PlayerList", "Health", "EmotesMenu", "SelfView" }
local SHADE_TRANSPARENCY = 1

if LocalPlayer:GetAttribute(DONE_ATTRIBUTE) then
	return
end

LocalPlayer:SetAttribute(GATE_ATTRIBUTE, true)

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Rng = Random.new(os.clock() * 1000 % 2147483647)

local Active = true
local Finished = false
local MainGui = nil
local MusicSound = nil
local Controls = nil
local AnchoredParts = {}
local SavedCore = {}
local Connections = {}
local ResetBlocker = nil

local function getCoreType(name)
	local ok, kind = pcall(function()
		return Enum.CoreGuiType[name]
	end)
	if ok then
		return kind
	end
	return nil
end

local function storeCoreState()
	for _, name in CORE_TYPES do
		local kind = getCoreType(name)
		if kind then
			local ok, value = pcall(function()
				return StarterGui:GetCoreGuiEnabled(kind)
			end)
			if ok then
				SavedCore[name] = value
			end
		end
	end
end

local function applyCoreState(state)
	for _, name in CORE_TYPES do
		local kind = getCoreType(name)
		if kind then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(kind, state)
			end)
		end
	end
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", state)
	end)
end

local function restoreCoreState()
	for name, value in SavedCore do
		local kind = getCoreType(name)
		if kind then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(kind, value)
			end)
		end
	end
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", true)
	end)
	table.clear(SavedCore)
end

local function blockReset()
	if not ResetBlocker then
		ResetBlocker = Instance.new("BindableEvent")
		ResetBlocker.Name = "LoadingScreen_ResetBlock"
		ResetBlocker.Event:Connect(function() end)
	end
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", ResetBlocker)
	end)
end

local function unblockReset()
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", true)
	end)
	if ResetBlocker then
		pcall(function()
			ResetBlocker:Destroy()
		end)
		ResetBlocker = nil
	end
end

local function resolveMusic()
	if MusicSound and MusicSound.Parent then
		return MusicSound
	end
	local box = SoundService:FindFirstChild(MUSIC_FOLDER_NAME)
	MusicSound = box and box:FindFirstChild(MUSIC_SOUND_NAME) or nil
	return MusicSound
end

local function holdMusic()
	local sound = resolveMusic()
	if not sound then
		return
	end
	if sound.Volume ~= 0 then
		sound.Volume = 0
	end
	if sound.IsPlaying then
		pcall(function()
			sound:Pause()
		end)
	end
end

local function buildBlur()
	local existing = Lighting:FindFirstChild(BLUR_NAME)
	if existing then
		existing:Destroy()
	end
	local blur = Instance.new("BlurEffect")
	blur.Name = BLUR_NAME
	blur.Size = 0
	blur.Enabled = true
	blur.Parent = Lighting
	return blur
end

local function waitForPath(root, path, timeout)
	local current = root
	local deadline = os.clock() + (timeout or 10)
	for _, name in path do
		local child = current:FindFirstChild(name)
		while not child and os.clock() < deadline do
			task.wait(0.05)
			child = current:FindFirstChild(name)
		end
		if not child then
			return nil
		end
		current = child
	end
	return current
end

local AssetFolder = waitForPath(ReplicatedStorage, ASSET_FOLDER_PATH, TEMPLATE_TIMEOUT)

local function findTemplate(name, className)
	if not AssetFolder then
		return nil
	end
	local direct = AssetFolder:FindFirstChild(name)
	if direct and direct:IsA(className) then
		return direct
	end
	for _, item in AssetFolder:GetDescendants() do
		if item:IsA(className) then
			return item
		end
	end
	return nil
end

local function cloneTemplate(template)
	if not template then
		return nil
	end
	local ok, clone = pcall(function()
		return template:Clone()
	end)
	if ok then
		return clone
	end
	return nil
end

local function buildSpinner(parent)
	local spinner = cloneTemplate(findTemplate(SPINNER_INSTANCE_NAME, "ImageLabel"))

	if not spinner then
		spinner = Instance.new("ImageLabel")
		spinner.Image = FALLBACK_IMAGE_ID
		spinner.BackgroundTransparency = 1
		spinner.BorderSizePixel = 0
		spinner.ScaleType = Enum.ScaleType.Fit
		spinner.ResampleMode = Enum.ResamplerMode.Default
		spinner.Size = FALLBACK_SPINNER_SIZE
	end

	spinner.Name = "Spinner"
	spinner.AnchorPoint = Vector2.new(0.5, 0.5)
	spinner.Position = SPINNER_POSITION
	spinner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	spinner.Rotation = 0
	spinner.Visible = true
	spinner.ZIndex = 2

	if spinner.Size == UDim2.new() then
		spinner.Size = FALLBACK_SPINNER_SIZE
	end

	if not spinner:FindFirstChildOfClass("UIAspectRatioConstraint") then
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.AspectRatio = 1
		ratio.DominantAxis = Enum.DominantAxis.Height
		ratio.Parent = spinner
	end

	if not spinner:FindFirstChildOfClass("UISizeConstraint") then
		local sizeLimit = Instance.new("UISizeConstraint")
		sizeLimit.MinSize = SPINNER_MIN_PIXELS
		sizeLimit.MaxSize = SPINNER_MAX_PIXELS
		sizeLimit.Parent = spinner
	end

	spinner.Parent = parent
	return spinner
end

local function buildText(parent)
	local label = cloneTemplate(findTemplate(TEXT_INSTANCE_NAME, "TextLabel"))

	if not label then
		label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Size = TEXT_FALLBACK_SIZE
	end

	label.Name = "LoadingText"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.SizeConstraint = Enum.SizeConstraint.RelativeXY
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Visible = true
	label.ZIndex = 3

	if label.Size == UDim2.new() then
		label.Size = TEXT_FALLBACK_SIZE
	end

	local base = label.Text
	base = string.gsub(base, "%.+$", "")
	if base == "" then
		base = TEXT_BASE
	end

	label.Text = base
	label.Parent = parent
	return label, base
end

local function buildGui()
	local existing = PlayerGui:FindFirstChild(GUI_NAME)
	if existing then
		existing:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2000000
	gui.Enabled = true
	gui.Parent = PlayerGui

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.Position = UDim2.fromScale(0, 0)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = SHADE_TRANSPARENCY
	shade.BorderSizePixel = 0
	shade.Active = true
	shade.Selectable = false
	shade.ZIndex = 1
	shade.Parent = gui

	local spinner = buildSpinner(gui)
	local label, base = buildText(gui)

	return gui, spinner, label, base
end

local function bindFreeze()
	local keys = {
		Enum.PlayerActions.CharacterForward,
		Enum.PlayerActions.CharacterBackward,
		Enum.PlayerActions.CharacterLeft,
		Enum.PlayerActions.CharacterRight,
		Enum.PlayerActions.CharacterJump,
		Enum.KeyCode.W,
		Enum.KeyCode.A,
		Enum.KeyCode.S,
		Enum.KeyCode.D,
		Enum.KeyCode.Up,
		Enum.KeyCode.Down,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.Space,
		Enum.KeyCode.Slash,
		Enum.KeyCode.Tab,
		Enum.KeyCode.LeftShift,
		Enum.KeyCode.RightShift,
		Enum.KeyCode.E,
		Enum.KeyCode.Q,
		Enum.KeyCode.R,
		Enum.KeyCode.F,
		Enum.KeyCode.F2,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.ButtonL2,
		Enum.KeyCode.ButtonR2,
		Enum.KeyCode.Thumbstick1,
		Enum.KeyCode.Thumbstick2,
		Enum.UserInputType.MouseButton2,
		Enum.UserInputType.MouseWheel,
	}
	pcall(function()
		ContextActionService:BindActionAtPriority(ACTION_NAME, function()
			return Enum.ContextActionResult.Sink
		end, false, ACTION_PRIORITY, table.unpack(keys))
	end)
end

local function unbindFreeze()
	pcall(function()
		ContextActionService:UnbindAction(ACTION_NAME)
	end)
end

local function loadControls()
	local playerScripts = LocalPlayer:FindFirstChildOfClass("PlayerScripts")
	if not playerScripts then
		playerScripts = LocalPlayer:WaitForChild("PlayerScripts", 15)
	end
	if not playerScripts then
		return
	end
	local module = playerScripts:FindFirstChild("PlayerModule") or playerScripts:WaitForChild("PlayerModule", 15)
	if not module then
		return
	end
	local ok, api = pcall(function()
		return require(module):GetControls()
	end)
	if ok and api then
		Controls = api
	end
end

local function freezeCharacter()
	local character = LocalPlayer.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
	if root and root:IsA("BasePart") then
		if AnchoredParts[root] == nil then
			AnchoredParts[root] = root.Anchored
		end
		root.Anchored = true
	end
end

local function releaseCharacter()
	for part, state in AnchoredParts do
		if part.Parent then
			pcall(function()
				part.Anchored = state
			end)
		end
	end
	table.clear(AnchoredParts)
end

local function resolveMainGui()
	if MainGui and MainGui.Parent then
		return MainGui
	end
	MainGui = PlayerGui:FindFirstChild(MAIN_GUI_NAME)
	return MainGui
end

local function getLocalData()
	local data = nil
	pcall(function()
		local shared = ReplicatedStorage:WaitForChild("Shared", 10)
		local client = shared and shared:WaitForChild("Client", 10)
		local module = client and client:WaitForChild("LocalData", 10)
		if module then
			data = require(module)
		end
	end)
	return data
end

storeCoreState()
applyCoreState(false)
blockReset()
bindFreeze()
holdMusic()

local Blur = buildBlur()
local Gui, Spinner, Label, LabelBase = buildGui()

local SpinnerFinalTransparency = Spinner.ImageTransparency
local LabelFinalTransparency = Label.TextTransparency
local LabelFinalStroke = Label.TextStrokeTransparency

Spinner.ImageTransparency = 1
Label.TextTransparency = 1
Label.TextStrokeTransparency = 1

local function layoutText()
	if not Label.Parent or not Spinner.Parent then
		return
	end
	local offset = math.round(Spinner.AbsoluteSize.Y * 0.5) + TEXT_GAP_PIXELS
	Label.AnchorPoint = Vector2.new(0.5, 0)
	Label.Position = UDim2.new(0.5, 0, 0.5, offset)
end

layoutText()
table.insert(Connections, Spinner:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutText))

local Camera = workspace.CurrentCamera
if not Camera then
	repeat
		task.wait()
		Camera = workspace.CurrentCamera
	until Camera
end

local SavedCameraType = Camera.CameraType
local SavedMouseIcon = UserInputService.MouseIconEnabled
local FrozenCFrame = Camera.CFrame

Camera.CameraType = Enum.CameraType.Scriptable
UserInputService.MouseIconEnabled = false

task.spawn(loadControls)

local InInfo = TweenInfo.new(BLUR_IN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
TweenService:Create(Blur, InInfo, { Size = BLUR_SIZE }):Play()
TweenService:Create(Spinner, InInfo, { ImageTransparency = SpinnerFinalTransparency }):Play()
TweenService:Create(Label, InInfo, {
	TextTransparency = LabelFinalTransparency,
	TextStrokeTransparency = LabelFinalStroke,
}):Play()

local Rotation = 0
local CurrentDuration = SPIN_BASE
local TargetDuration = SPIN_BASE
local NextChange = Rng:NextNumber(SPIN_CHANGE_MIN, SPIN_CHANGE_MAX)

table.insert(Connections, RunService.RenderStepped:Connect(function(dt)
	if not Active then
		return
	end

	NextChange -= dt
	if NextChange <= 0 then
		TargetDuration = Rng:NextNumber(SPIN_MIN, SPIN_MAX)
		NextChange = Rng:NextNumber(SPIN_CHANGE_MIN, SPIN_CHANGE_MAX)
	end

	CurrentDuration += (TargetDuration - CurrentDuration) * math.min(dt * SPIN_SMOOTH, 1)
	Rotation = (Rotation + (360 / CurrentDuration) * dt) % 360

	if Spinner.Parent then
		Spinner.Rotation = Rotation
	end

	if Camera then
		Camera.CameraType = Enum.CameraType.Scriptable
		Camera.CFrame = FrozenCFrame
	end
end))

local GuardClock = 0
local DotClock = 0
local DotIndex = 1

table.insert(Connections, RunService.Heartbeat:Connect(function(dt)
	if not Active then
		return
	end

	DotClock += dt
	if DotClock >= DOT_STEP then
		DotClock -= DOT_STEP
		DotIndex = DotIndex % #DOT_STATES + 1
		if Label.Parent then
			Label.Text = LabelBase .. DOT_STATES[DotIndex]
		end
	end

	GuardClock += dt
	if GuardClock < GUARD_INTERVAL then
		return
	end
	GuardClock = 0

	local mainGui = resolveMainGui()
	if mainGui and mainGui.Enabled then
		mainGui.Enabled = false
	end

	if Gui.Parent then
		Gui.Enabled = true
		Gui.DisplayOrder = 2000000
	end

	if Spinner.Parent then
		Spinner.Visible = true
		Spinner.AnchorPoint = Vector2.new(0.5, 0.5)
		Spinner.Position = SPINNER_POSITION
	end

	if Label.Parent then
		Label.Visible = true
		layoutText()
	end

	applyCoreState(false)
	blockReset()
	holdMusic()

	if Controls then
		pcall(function()
			Controls:Disable()
		end)
	end

	freezeCharacter()
end))

table.insert(Connections, LocalPlayer.CharacterAdded:Connect(function()
	if not Active then
		return
	end
	table.clear(AnchoredParts)
	task.defer(function()
		if Active then
			freezeCharacter()
		end
	end)
end))

local function finish()
	if Finished then
		return
	end
	Finished = true

	local FadeInfo = TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	pcall(function()
		TweenService:Create(Spinner, FadeInfo, { ImageTransparency = 1 }):Play()
		TweenService:Create(Label, FadeInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(Blur, FadeInfo, { Size = 0 }):Play()
	end)

	task.wait(FADE_TIME)

	Active = false

	for _, conn in Connections do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(Connections)

	unbindFreeze()
	unblockReset()
	releaseCharacter()

	if Controls then
		pcall(function()
			Controls:Enable()
		end)
	end

	pcall(function()
		if Camera then
			Camera.CameraType = SavedCameraType == Enum.CameraType.Scriptable and Enum.CameraType.Custom
				or SavedCameraType
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				Camera.CameraSubject = humanoid
			end
		end
	end)

	pcall(function()
		UserInputService.MouseIconEnabled = SavedMouseIcon
	end)

	restoreCoreState()

	local mainGui = resolveMainGui()
	if mainGui then
		pcall(function()
			mainGui.Enabled = true
		end)
	end

	if Blur then
		pcall(function()
			Blur:Destroy()
		end)
	end

	if Gui then
		pcall(function()
			Gui:Destroy()
		end)
	end

	LocalPlayer:SetAttribute(DONE_ATTRIBUTE, true)
	LocalPlayer:SetAttribute(GATE_ATTRIBUTE, false)
end

task.delay(LOAD_TIME + DATA_EXTRA_WAIT + SAFETY_EXTRA_TIME, function()
	finish()
end)

local LocalData = getLocalData()

local Deadline = os.clock() + LOAD_TIME
while os.clock() < Deadline do
	task.wait(0.1)
end

if LocalData then
	local hardDeadline = os.clock() + DATA_EXTRA_WAIT
	while not LocalData.IsLoaded and os.clock() < hardDeadline do
		task.wait(0.1)
	end
end

finish()