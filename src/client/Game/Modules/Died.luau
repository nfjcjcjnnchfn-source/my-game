local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local LocalPlayer = Players.LocalPlayer

local GUI_NAME = "Died_Gui"
local FRAME_NAME = "Died_Frame"
local TEXT_NAME = "DiedTxt"
local FADE_TIME = 0.5
local RESOLVE_TIMEOUT = 5

local Died = {}
Died.RestartOnSpawn = false

local Baselines = {}
local Targets = {}
local FadeToken = 0
local Gui = nil
local Frame = nil
local Bonds = {}
local CharBonds = {}
local Booted = false
local Shown = false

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
		if FadeToken ~= token or not Gui or not Gui.Parent then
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

local function HideInstant()
	if not Gui or not Gui.Parent or not Frame or not Frame.Parent then
		return
	end
	FadeToken += 1
	Collect(Frame)
	Apply(1)
	Gui.Enabled = false
	Shown = false
end

local function Adopt(gui: Instance)
	if not gui:IsA("ScreenGui") then
		return false
	end

	local frame = gui:FindFirstChild(FRAME_NAME) or gui:WaitForChild(FRAME_NAME, RESOLVE_TIMEOUT)
	if not frame then
		return false
	end

	if gui.ResetOnSpawn then
		gui.ResetOnSpawn = false
	end

	if Gui and Gui ~= gui and Gui.Parent then
		Gui:Destroy()
	end

	Gui = gui
	Frame = frame
	FadeToken += 1

	if not Shown then
		Collect(Frame)
		Apply(1)
		Gui.Enabled = false
	end

	return true
end

local function Resolve()
	if Gui and Gui.Parent and Frame and Frame.Parent then
		return true
	end

	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end

	local gui = playerGui:FindFirstChild(GUI_NAME)
	if not gui then
		return false
	end

	return Adopt(gui)
end

local function Show()
	if not Resolve() then
		return
	end

	FadeToken += 1
	local token = FadeToken

	Collect(Frame)
	Apply(0)

	local label = Frame:FindFirstChild(TEXT_NAME)
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		local texts = ClientDataStorage.DiedTexts
		if type(texts) == "table" and #texts > 0 then
			label.Text = texts[math.random(1, #texts)]
		end
	end

	Shown = true
	Gui.Enabled = true

	Fade(0, 1, token)
end

local function Hide()
	if not Resolve() then
		Shown = false
		return
	end

	if not Shown and not Gui.Enabled then
		return
	end

	FadeToken += 1
	local token = FadeToken

	Collect(Frame)

	if not Gui.Enabled then
		Apply(1)
		Shown = false
		return
	end

	if not Fade(1, 0, token) then
		return
	end

	Gui.Enabled = false
	Apply(1)
	Shown = false
end

local function DropChar()
	for _, bond in CharBonds do
		bond:Disconnect()
	end
	table.clear(CharBonds)
end

local function BindChar(char: Instance?)
	DropChar()

	if not char or not char.Parent then
		return
	end

	local humanoid = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", RESOLVE_TIMEOUT)
	if not humanoid or not char.Parent then
		return
	end

	if humanoid.Health > 0 then
		Shown = false
		task.spawn(Hide)
	end

	CharBonds[#CharBonds + 1] = humanoid.Died:Connect(function()
		task.spawn(Show)
	end)
end

function Died:Init()
	DisableTemplateReset()

	if not Booted then
		Booted = true

		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			or LocalPlayer:WaitForChild("PlayerGui", RESOLVE_TIMEOUT)

		if playerGui then
			Bonds[#Bonds + 1] = playerGui.ChildAdded:Connect(function(child)
				if child.Name ~= GUI_NAME then
					return
				end
				task.defer(function()
					if child.Parent then
						Adopt(child)
					end
				end)
			end)
		end
	end

	task.spawn(function()
		Resolve()
		HideInstant()
	end)

	BindChar(LocalPlayer.Character)
end

function Died:OnCharacterAdded(char)
	DisableTemplateReset()
	Resolve()
	BindChar(char)
end

function Died:Stop()
	DropChar()
end

function Died:Destroy()
	DropChar()

	for _, bond in Bonds do
		bond:Disconnect()
	end
	table.clear(Bonds)

	Booted = false
	Gui = nil
	Frame = nil
	Shown = false
end

return Died