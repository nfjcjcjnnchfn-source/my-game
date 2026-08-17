local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local LOAD_TIME = 20
local DATA_EXTRA_WAIT = 10
local FADE_TIME = 0.5
local BLUR_IN_TIME = 0.35
local BLUR_SIZE = 26
local IMAGE_ID = "rbxassetid://17119859025"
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
local CORE_TYPES = { "Backpack", "Chat", "PlayerList", "Health", "EmotesMenu", "SelfView" }

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Rng = Random.new(os.clock() * 1000 % 2147483647)

local Active = true
local MainGui = nil
local Controls = nil
local AnchoredParts = {}
local SavedCore = {}
local Connections = {}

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
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.Active = true
	shade.Selectable = false
	shade.ZIndex = 1
	shade.Parent = gui

	local spinner = Instance.new("ImageLabel")
	spinner.Name = "Spinner"
	spinner.Image = IMAGE_ID
	spinner.BackgroundTransparency = 1
	spinner.BorderSizePixel = 0
	spinner.AnchorPoint = Vector2.new(0.5, 0.5)
	spinner.Position = UDim2.fromScale(0.5, 0.5)
	spinner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	spinner.Size = UDim2.fromScale(0.11, 0.11)
	spinner.ScaleType = Enum.ScaleType.Fit
	spinner.ResampleMode = Enum.ResamplerMode.Default
	spinner.ImageTransparency = 1
	spinner.ZIndex = 2
	spinner.Parent = gui

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = spinner

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(56, 56)
	sizeLimit.MaxSize = Vector2.new(180, 180)
	sizeLimit.Parent = spinner

	return gui, spinner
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
bindFreeze()

local Blur = buildBlur()
local Gui, Spinner = buildGui()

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

TweenService:Create(Blur, TweenInfo.new(BLUR_IN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
	Size = BLUR_SIZE,
}):Play()

TweenService:Create(Spinner, TweenInfo.new(BLUR_IN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
	ImageTransparency = 0,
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

table.insert(Connections, RunService.Heartbeat:Connect(function(dt)
	if not Active then
		return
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

	applyCoreState(false)

	if Controls then
		pcall(function()
			Controls:Disable()
		end)
	end

	freezeCharacter()
end))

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

local FadeInfo = TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

TweenService:Create(Spinner, FadeInfo, { ImageTransparency = 1 }):Play()
TweenService:Create(Blur, FadeInfo, { Size = 0 }):Play()

task.wait(FADE_TIME)

Active = false

for _, conn in Connections do
	pcall(function()
		conn:Disconnect()
	end)
end
table.clear(Connections)

unbindFreeze()
releaseCharacter()

if Controls then
	pcall(function()
		Controls:Enable()
	end)
end

if Camera then
	Camera.CameraType = SavedCameraType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or SavedCameraType
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		Camera.CameraSubject = humanoid
	end
end

UserInputService.MouseIconEnabled = SavedMouseIcon

restoreCoreState()

local mainGui = resolveMainGui()
if mainGui then
	mainGui.Enabled = true
end

if Blur then
	Blur:Destroy()
end

if Gui then
	Gui:Destroy()
end