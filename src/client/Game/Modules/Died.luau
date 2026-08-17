local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Died = {};
Died.conns = {};

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local LocalPlayer = Players.LocalPlayer

local GUI_NAME = "Died_Gui"
local FRAME_NAME = "Died_Frame"
local TEXT_NAME = "DiedTxt"
local FADE_TIME = 0.5

local Baselines = {}
local Targets = {}
local FadeToken = 0
local Gui = nil
local Guarded = false

local function GetPath(instance: Instance, root: Instance): string
	local path = instance.Name
	local current = instance.Parent

	while current and current ~= root do
		path = current.Name .. "/" .. path
		current = current.Parent
	end

	return path
end

local function AddTarget(instance: Instance, root: Instance, property: string)
	local ok, current = pcall(function()
		return (instance :: any)[property]
	end)

	if not ok or type(current) ~= "number" then
		return
	end

	local key = GetPath(instance, root) .. "#" .. property
	local base = Baselines[key]

	if base == nil then
		base = current
		Baselines[key] = base
	end

	table.insert(Targets, { Instance = instance, Property = property, Base = base })
end

local function CollectFrom(instance: Instance, root: Instance)
	if instance:IsA("UIStroke") then
		AddTarget(instance, root, "Transparency")
		return
	end

	if not instance:IsA("GuiObject") then
		return
	end

	AddTarget(instance, root, "BackgroundTransparency")

	if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
		AddTarget(instance, root, "TextTransparency")
		AddTarget(instance, root, "TextStrokeTransparency")
	end

	if instance:IsA("ImageLabel") or instance:IsA("ImageButton") then
		AddTarget(instance, root, "ImageTransparency")
	end

	if instance:IsA("ScrollingFrame") then
		AddTarget(instance, root, "ScrollBarImageTransparency")
	end

	if instance:IsA("CanvasGroup") then
		AddTarget(instance, root, "GroupTransparency")
	end
end

local function Collect(frame: Instance)
	table.clear(Targets)

	CollectFrom(frame, frame)

	for _, descendant in frame:GetDescendants() do
		CollectFrom(descendant, frame)
	end
end

local function Apply(alpha: number)
	for _, target in Targets do
		local instance = target.Instance
		if instance.Parent then
			local value = target.Base + (1 - target.Base) * (1 - alpha)
			pcall(function()
				(instance :: any)[target.Property] = value
			end)
		end
	end
end

local function Fade(from: number, to: number, token: number): boolean
	local started = os.clock()

	while true do
		if FadeToken ~= token then
			return false
		end

		local progress = (os.clock() - started) / FADE_TIME
		if progress >= 1 then
			break
		end

		Apply(from + (to - from) * progress)
		RunService.RenderStepped:Wait()
	end

	if FadeToken ~= token then
		return false
	end

	Apply(to)
	return true
end

local function DisableTemplateReset()
	local template = StarterGui:FindFirstChild(GUI_NAME)
	if template and template:IsA("ScreenGui") and template.ResetOnSpawn then
		template.ResetOnSpawn = false
	end
end

local function StartGuard(playerGui: Instance)
	if Guarded then
		return
	end
	Guarded = true

	playerGui.ChildAdded:Connect(function(child)
		if child.Name ~= GUI_NAME then
			return
		end
		if Gui and Gui.Parent and child ~= Gui then
			child:Destroy()
		end
	end)
end

local function Resolve()
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil, nil
	end

	StartGuard(playerGui)

	local gui = Gui
	if not gui or gui.Parent ~= playerGui then
		gui = playerGui:FindFirstChild(GUI_NAME)
	end

	if not gui or not gui:IsA("ScreenGui") then
		return nil, nil
	end

	if gui.ResetOnSpawn then
		gui.ResetOnSpawn = false
	end

	Gui = gui

	local frame = gui:FindFirstChild(FRAME_NAME)
	if not frame then
		return nil, nil
	end

	return gui, frame
end

local function Show()
	local gui, frame = Resolve()
	if not gui or not frame then
		return
	end

	FadeToken += 1
	local token = FadeToken

	Collect(frame)
	Apply(0)

	local label = frame:FindFirstChild(TEXT_NAME)
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		local texts = ClientDataStorage.DiedTexts
		if type(texts) == "table" and #texts > 0 then
			label.Text = texts[math.random(1, #texts)]
		end
	end

	gui.Enabled = true

	Fade(0, 1, token)
end

local function Hide()
	local gui, frame = Resolve()
	if not gui or not frame or not gui.Enabled then
		return
	end

	FadeToken += 1
	local token = FadeToken

	Collect(frame)

	if not Fade(1, 0, token) then
		return
	end

	gui.Enabled = false
	Apply(1)
end

function Died:Init()
	DisableTemplateReset()

	task.spawn(Hide)

	local current_char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local humanoid = current_char:WaitForChild("Humanoid")

	local new_cnn = humanoid.Died:Connect(function()
		task.spawn(Show)
	end)

	table.insert(Died.conns, new_cnn)
end

function Died:Stop()
	for _, conn in Died.conns do
		if conn.Connected then
			conn:Disconnect()
		end
	end

	Died.conns = {}
end

return Died;