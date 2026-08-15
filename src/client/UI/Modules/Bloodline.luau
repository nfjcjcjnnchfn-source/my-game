local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

local GUI_NAME = "Main_Gui"
local ROOT_FRAME = "Bloodline_Frame"
local STATS_FOLDER = "HiddenStats"

local HEAD_NAME = "Head_Txt"
local LABEL_NAME = "ValueTxt"

local STEP_TIMEOUT = 10
local RETRY_DELAY = 1
local MAX_RETRIES = 5

local POPUP_NAME = "BloodlinePopup"
local POPUP_TIME = 0.9
local POPUP_RISE = 0.5
local POPUP_GAIN_COLOR = Color3.fromRGB(120, 255, 120)
local POPUP_LOSS_COLOR = Color3.fromRGB(255, 110, 110)
local MAX_POPUPS = 4

local FLASH_TIME = 0.35
local FLASH_COLOR = Color3.fromRGB(255, 225, 120)

local TARGETS = {
	{
		Id = "Bloodline",
		Stat = "Bloodline",
		Class = "NumberValue",
		Container = "BloodRequire_Frame",
		Paths = {
			{ "DetailsF", "BloodRequire_Frame", HEAD_NAME, LABEL_NAME },
			{ "BloodRequire_Frame", HEAD_NAME, LABEL_NAME },
		},
	},
	{
		Id = "Multiplier",
		Stat = "BloodlineMultiplier",
		Class = "NumberValue",
		Container = "CurrentMultiplier_Frame",
		Paths = {
			{ "CurrentMultiplier_Frame", "CurrentMultiplier_Frame", HEAD_NAME, LABEL_NAME },
			{ "DetailsF", "CurrentMultiplier_Frame", "CurrentMultiplier_Frame", HEAD_NAME, LABEL_NAME },
			{ "DetailsF", "CurrentMultiplier_Frame", HEAD_NAME, LABEL_NAME },
			{ "CurrentMultiplier_Frame", HEAD_NAME, LABEL_NAME },
		},
	},
	{
		Id = "Rank",
		Stat = "BloodlineRank",
		Class = "StringValue",
		Container = "CurrentRank_Frame",
		Paths = {
			{ "DetailsF", "CurrentRank_Frame", HEAD_NAME, LABEL_NAME },
			{ "CurrentRank_Frame", HEAD_NAME, LABEL_NAME },
		},
	},
}

local Bloodline = {}

Bloodline.connections = {}
Bloodline.labels = {}
Bloodline.values = {}
Bloodline.Count = 0
Bloodline.Tier = 1
Bloodline.ActivePopups = 0
Bloodline.Generation = 0

local function Track(connection)
	table.insert(Bloodline.connections, connection)
	return connection
end

local function ResolveByPath(root: Instance, path)
	local node = root

	for _, childName in path do
		node = node:FindFirstChild(childName)
		if not node then
			return nil
		end
	end

	if not node:IsA("TextLabel") then
		return nil
	end

	return node
end

local function ResolveBySearch(root: Instance, containerName: string)
	local container = root:FindFirstChild(containerName, true)
	if not container then
		return nil
	end

	local head = container:FindFirstChild(HEAD_NAME, true) or container
	local label = head:FindFirstChild(LABEL_NAME, true)

	if not label or not label:IsA("TextLabel") then
		return nil
	end

	return label
end

local function ResolveLabel(root: Instance, target)
	for _, path in target.Paths do
		local label = ResolveByPath(root, path)
		if label then
			return label
		end
	end

	local label = ResolveBySearch(root, target.Container)
	if label then
		return label
	end

	warn("[Bloodline] Label not resolved for target " .. target.Id)
	return nil
end

local function ClearPopups()
	local label = Bloodline.labels.Bloodline

	if label and label.Parent and label.Parent.Parent then
		for _, child in label.Parent.Parent:GetChildren() do
			if child.Name == POPUP_NAME then
				child:Destroy()
			end
		end
	end

	Bloodline.ActivePopups = 0
end

local function ShowPopup(delta: number)
	local label = Bloodline.labels.Bloodline
	if not label or not label.Parent then
		return
	end
	if delta == 0 then
		return
	end
	if Bloodline.ActivePopups >= MAX_POPUPS then
		return
	end

	local holder = label.Parent.Parent
	if not holder or not holder:IsA("GuiObject") then
		return
	end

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
	popup.TextColor3 = delta > 0 and POPUP_GAIN_COLOR or POPUP_LOSS_COLOR
	popup.TextStrokeTransparency = 0.4
	popup.Text = (delta > 0 and "+" or "-") .. BloodlineData.Format(math.abs(delta))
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

local function Flash(label: TextLabel?)
	if not label or not label.Parent then
		return
	end

	local original = label.TextColor3
	label.TextColor3 = FLASH_COLOR

	local tween = TweenService:Create(
		label,
		TweenInfo.new(FLASH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextColor3 = original }
	)

	tween:Play()
end

local function SetText(id: string, text: string)
	local label = Bloodline.labels[id]
	if label and label.Parent and label.Text ~= text then
		label.Text = text
	end
end

local function ApplyBloodline(value: number, animate: boolean)
	local newCount = math.max(0, math.floor(tonumber(value) or 0))
	local delta = newCount - Bloodline.Count

	Bloodline.Count = newCount
	SetText("Bloodline", BloodlineData.Format(newCount))

	if animate and delta ~= 0 then
		ShowPopup(delta)
	end
end

local function ApplyMultiplier(value: number, animate: boolean)
	SetText("Multiplier", BloodlineData.FormatMultiplier(value))

	if animate then
		Flash(Bloodline.labels.Multiplier)
	end
end

local function ApplyRank(value: string, animate: boolean)
	local text = tostring(value)
	if text == "" then
		text = BloodlineData.Tiers[1].Rank
	end

	SetText("Rank", text)

	if animate then
		Flash(Bloodline.labels.Rank)
	end
end

local function Apply(id: string, value: any, animate: boolean)
	if id == "Bloodline" then
		ApplyBloodline(value, animate)
	elseif id == "Multiplier" then
		ApplyMultiplier(value, animate)
	elseif id == "Rank" then
		ApplyRank(value, animate)
	end
end

function Bloodline:Init()
	self.Generation += 1
	local generation = self.Generation

	task.spawn(function()
		local gui = PlayerGui:WaitForChild(GUI_NAME, STEP_TIMEOUT)
		if not gui then
			warn("[Bloodline] Not found: " .. GUI_NAME)
			return
		end
		if generation ~= self.Generation then
			return
		end

		local root = gui:WaitForChild(ROOT_FRAME, STEP_TIMEOUT)
		if not root then
			warn("[Bloodline] Not found: " .. ROOT_FRAME)
			return
		end
		if generation ~= self.Generation then
			return
		end

		local resolved = 0

		for attempt = 1, MAX_RETRIES do
			if generation ~= self.Generation then
				return
			end

			resolved = 0
			table.clear(self.labels)

			for _, target in TARGETS do
				local label = ResolveLabel(root, target)
				if label then
					self.labels[target.Id] = label
					resolved += 1
				end
			end

			if resolved == #TARGETS then
				break
			end

			task.wait(RETRY_DELAY)
		end

		if resolved == 0 then
			warn("[Bloodline] No labels resolved, module inactive")
			return
		end

		ClearPopups()

		self.Count = 0
		SetText("Bloodline", BloodlineData.Format(BloodlineData.Tiers[1].Start))
		SetText("Multiplier", BloodlineData.FormatMultiplier(BloodlineData.Tiers[1].Multiplier))
		SetText("Rank", BloodlineData.Tiers[1].Rank)

		local folder = Player:WaitForChild(STATS_FOLDER, STEP_TIMEOUT)
		if not folder then
			warn("[Bloodline] Folder " .. STATS_FOLDER .. " not found on player")
			return
		end
		if generation ~= self.Generation then
			return
		end

		for _, target in TARGETS do
			if not self.labels[target.Id] then
				continue
			end

			local stat = folder:WaitForChild(target.Stat, STEP_TIMEOUT)
			if not stat then
				warn("[Bloodline] Value " .. target.Stat .. " not found in " .. STATS_FOLDER)
				continue
			end
			if generation ~= self.Generation then
				return
			end

			self.values[target.Id] = stat
			Apply(target.Id, stat.Value, false)

			Track(stat:GetPropertyChangedSignal("Value"):Connect(function()
				if generation ~= self.Generation then
					return
				end
				Apply(target.Id, stat.Value, true)
			end))
		end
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

	table.clear(self.labels)
	table.clear(self.values)
	self.Count = 0
	self.Tier = 1
end

return Bloodline