local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local DEBUG = true


local GUI_NAME = "Main_Gui"
local FRAME_NAME = "Bloodline_Frame"
local VALUE_PATH = { "DetailsF", "BloodRequire_Frame", "Head_Txt", "ValueTxt" }

local STATS_FOLDER = "HiddenStats"
local STAT_NAME = "Bloodline"

local STEP_TIMEOUT = 10
local RETRY_DELAY = 1
local MAX_RETRIES = 5

local POPUP_NAME  = "BloodlinePopup"
local POPUP_TIME  = 0.9
local POPUP_RISE  = 0.5
local POPUP_COLOR = Color3.fromRGB(120, 255, 120)
local MAX_POPUPS  = 4

local Bloodline = {}

Bloodline.connections = {}
Bloodline.ValueTxt = nil
Bloodline.Count = 0
Bloodline.ActivePopups = 0
Bloodline.Generation = 0

local ClientData = nil

local function Log(message: string)
	if DEBUG then
		print("[Bloodline] " .. message)
	end
end

local function GetClientData()
	if ClientData ~= nil then return ClientData end

	local ok, result = pcall(function()
		local module = ReplicatedStorage:FindFirstChild("ClientDataStorage", true)
		if module and module:IsA("ModuleScript") then
			return require(module)
		end
		return false
	end)

	ClientData = (ok and result) or false
	return ClientData
end

local function Track(connection)
	table.insert(Bloodline.connections, connection)
	return connection
end

local function Format(value: number): string
	local data = GetClientData()
	if data and type(data.AddComas) == "function" then
		local ok, text = pcall(data.AddComas, value)
		if ok and text then
			return tostring(text)
		end
	end
	return tostring(value)
end



local function ResolveValueLabel(): TextLabel?
	local gui = PlayerGui:WaitForChild(GUI_NAME, STEP_TIMEOUT)
	if not gui then
		warn("[Bloodline] Not found: " .. GUI_NAME)
		return nil
	end

	local node = gui:WaitForChild(FRAME_NAME, STEP_TIMEOUT)
	if not node then
		warn("[Bloodline] Not found: " .. FRAME_NAME)
		return nil
	end

	for _, childName in VALUE_PATH do
		node = node:WaitForChild(childName, STEP_TIMEOUT)
		if not node then
			warn("[Bloodline] Not found in path: " .. childName)
			return nil
		end
	end

	if not node:IsA("TextLabel") then
		warn("[Bloodline] ValueTxt is not a TextLabel, it is " .. node.ClassName)
		return nil
	end

	return node
end

local function ClearPopups()
	local label = Bloodline.ValueTxt

	if label and label.Parent and label.Parent.Parent then
		for _, child in label.Parent.Parent:GetChildren() do
			if child.Name == POPUP_NAME then
				child:Destroy()
			end
		end
	end

	Bloodline.ActivePopups = 0
end

local function ShowPopup(amount: number)
	local label = Bloodline.ValueTxt
	if not label or not label.Parent then return end
	if Bloodline.ActivePopups >= MAX_POPUPS then return end


	local holder = label.Parent.Parent
	if not holder or not holder:IsA("GuiObject") then return end

	Bloodline.ActivePopups += 1

	local popup = Instance.new("TextLabel")
	popup.Name = POPUP_NAME
	popup.BackgroundTransparency = 1
	popup.Size = label.Size
	popup.Position = label.Position
	popup.AnchorPoint = label.AnchorPoint
	popup.Font = label.Font
	popup.TextScaled = label.TextScaled
	popup.TextSize = label.TextSize
	popup.TextColor3 = POPUP_COLOR
	popup.TextStrokeTransparency = 0.4
	popup.Text = "+" .. Format(amount)
	popup.ZIndex = label.ZIndex + 1
	popup.Parent = holder

	local goalPos = UDim2.new(
		popup.Position.X.Scale,
		popup.Position.X.Offset,
		popup.Position.Y.Scale - POPUP_RISE,
		popup.Position.Y.Offset
	)

	local tween = TweenService:Create(
		popup,
		TweenInfo.new(POPUP_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = goalPos, TextTransparency = 1, TextStrokeTransparency = 1 }
	)

	tween.Completed:Connect(function()
		Bloodline.ActivePopups = math.max(0, Bloodline.ActivePopups - 1)
		popup:Destroy()
	end)

	tween:Play()
end

local function Apply(value: number, animate: boolean)
	local newCount = math.max(0, math.floor(tonumber(value) or 0))
	local delta = newCount - Bloodline.Count

	Bloodline.Count = newCount

	local label = Bloodline.ValueTxt
	if label and label.Parent then
		label.Text = Format(newCount)
	end

	if animate and delta > 0 then
		ShowPopup(delta)
	end
end

function Bloodline:Init()
	self.Generation += 1
	local generation = self.Generation

	task.spawn(function()
		local label = nil

		for attempt = 1, MAX_RETRIES do
			if generation ~= self.Generation then return end

			label = ResolveValueLabel()
			if label then break end

			Log(("label not ready, retry %d/%d"):format(attempt, MAX_RETRIES))
			task.wait(RETRY_DELAY)
		end

		if not label or generation ~= self.Generation then
			warn("[Bloodline] ValueTxt not resolved, module inactive")
			return
		end

		self.ValueTxt = label
		ClearPopups()

		self.Count = 0
		label.Text = Format(0)
		Log("label bound, text set to 0")

		local folder = Player:WaitForChild(STATS_FOLDER, STEP_TIMEOUT)
		if not folder then
			warn("[Bloodline] Folder " .. STATS_FOLDER .. " not found on player")
			return
		end
		if generation ~= self.Generation then return end

		local stat = folder:WaitForChild(STAT_NAME, STEP_TIMEOUT)
		if not stat then
			warn("[Bloodline] Value " .. STAT_NAME .. " not found in " .. STATS_FOLDER)
			return
		end
		if generation ~= self.Generation then return end

		Apply(stat.Value, false)
		Log("bound to stat, current value " .. tostring(stat.Value))

		Track(stat:GetPropertyChangedSignal("Value"):Connect(function()
			if generation ~= self.Generation then return end
			Apply(stat.Value, true)
		end))
	end)
end

function Bloodline:Stop()
	self.Generation += 1

	for _, connection in self.connections do
		if typeof(connection) == "RBXScriptConnection" and connection.Connected then
			connection:Disconnect()
		end
	end

	table.clear(self.connections)
	ClearPopups()

	self.ValueTxt = nil
	self.Count = 0
end

return Bloodline