local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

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
local RACE_LABEL_NAME = "Value_Txt"

local RACE_FRAME = "RaceSelect_Frame"
local ANGEL_BUTTON = "AngelBtn"
local DEMON_BUTTON = "DemonBtn"

local LOCK_IMAGE = "Locked_Img"

local SKILLS = {
	{ Id = "Hercules", Frame = "Skill_Frame_1", Attribute = "GodSkill_Hercules" },
	{ Id = "Ares", Frame = "Skill_Frame_2", Attribute = "GodSkill_Ares" },
	{ Id = "Poseidon", Frame = "Skill_Frame_3", Attribute = "GodSkill_Poseidon" },
}

local SOUND_FOLDER = "LocalSoundStorage"
local CLICK_SOUND = "Click_Sound"

local EVENTS_FOLDER = "Events"
local REMOTE_FOLDER = "Bloodline"
local REMOTE_NAME = "SelectRace"

local STEP_TIMEOUT = 10
local RETRY_DELAY = 1
local MAX_RETRIES = 5
local CLICK_COOLDOWN = 1

local FLASH_TIME = 0.35
local FLASH_COLOR = Color3.fromRGB(255, 225, 120)

local TARGETS = {
	{
		Id = "Bloodline",
		Stat = "Bloodline",
		Label = LABEL_NAME,
		Container = "BloodRequire_Frame",
		Paths = {
			{ "DetailsF", "BloodRequire_Frame", HEAD_NAME, LABEL_NAME },
			{ "BloodRequire_Frame", HEAD_NAME, LABEL_NAME },
		},
	},
	{
		Id = "Multiplier",
		Stat = "BloodlineMultiplier",
		Label = LABEL_NAME,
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
		Label = LABEL_NAME,
		Container = "CurrentRank_Frame",
		Paths = {
			{ "DetailsF", "CurrentRank_Frame", HEAD_NAME, LABEL_NAME },
			{ "CurrentRank_Frame", HEAD_NAME, LABEL_NAME },
		},
	},
	{
		Id = "Race",
		Stat = "BloodlineRace",
		Label = RACE_LABEL_NAME,
		Container = "CurrentRace_Frame",
		Paths = {
			{ "DetailsF", "CurrentRace_Frame", HEAD_NAME, RACE_LABEL_NAME },
			{ "CurrentRace_Frame", HEAD_NAME, RACE_LABEL_NAME },
		},
	},
	{
		Id = "Tier",
		Stat = "BloodlineTier",
	},
}

local Bloodline = {}

Bloodline.connections = {}
Bloodline.labels = {}
Bloodline.values = {}
Bloodline.LockImages = {}
Bloodline.Count = 0
Bloodline.Tier = 1
Bloodline.Race = ""
Bloodline.Gui = nil
Bloodline.Root = nil
Bloodline.RaceUi = nil
Bloodline.Remote = nil
Bloodline.Pending = false
Bloodline.LastClick = 0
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

local function ResolveBySearch(root: Instance, containerName: string, labelName: string)
	local container = root:FindFirstChild(containerName, true)
	if not container then
		return nil
	end

	local head = container:FindFirstChild(HEAD_NAME, true) or container
	local label = head:FindFirstChild(labelName, true)

	if not label or not label:IsA("TextLabel") then
		return nil
	end

	return label
end

local function ResolveLabel(root: Instance, target)
	if not target.Paths then
		return nil
	end

	for _, path in target.Paths do
		local label = ResolveByPath(root, path)
		if label then
			return label
		end
	end

	return ResolveBySearch(root, target.Container, target.Label)
end

local function ResolveRaceUi(scope: Instance?)
	if not scope then
		return nil
	end

	local frame = scope:FindFirstChild(RACE_FRAME) or scope:FindFirstChild(RACE_FRAME, true)
	if not frame or not frame:IsA("GuiObject") then
		return nil
	end

	local angel = frame:FindFirstChild(ANGEL_BUTTON, true)
	local demon = frame:FindFirstChild(DEMON_BUTTON, true)

	if not angel or not angel:IsA("GuiButton") then
		return nil
	end
	if not demon or not demon:IsA("GuiButton") then
		return nil
	end

	return { Frame = frame, Angel = angel, Demon = demon }
end

local function ResolveLockImage(scope: Instance?, frameName: string)
	if not scope then
		return nil
	end

	local frame = scope:FindFirstChild(frameName) or scope:FindFirstChild(frameName, true)
	if not frame then
		return nil
	end

	local image = frame:FindFirstChild(LOCK_IMAGE) or frame:FindFirstChild(LOCK_IMAGE, true)
	if not image or not image:IsA("GuiObject") then
		return nil
	end

	return image
end

local function FindRemote()
	local events = ReplicatedStorage:WaitForChild(EVENTS_FOLDER, STEP_TIMEOUT)
	if not events then
		return nil
	end

	local folder = events:WaitForChild(REMOTE_FOLDER, STEP_TIMEOUT)
	if not folder then
		return nil
	end

	local remote = folder:WaitForChild(REMOTE_NAME, STEP_TIMEOUT)
	if not remote or not remote:IsA("RemoteEvent") then
		return nil
	end

	return remote
end

local function EnsureRemote()
	local remote = Bloodline.Remote
	if remote and remote.Parent then
		return remote
	end

	local events = ReplicatedStorage:FindFirstChild(EVENTS_FOLDER)
	local folder = events and events:FindFirstChild(REMOTE_FOLDER)
	remote = folder and folder:FindFirstChild(REMOTE_NAME)

	if remote and remote:IsA("RemoteEvent") then
		Bloodline.Remote = remote
		return remote
	end

	Bloodline.Remote = nil
	return nil
end

local function PlayClick()
	local folder = SoundService:FindFirstChild(SOUND_FOLDER)
	local source = folder and folder:FindFirstChild(CLICK_SOUND)

	if not source or not source:IsA("Sound") then
		return
	end

	local clone = source:Clone()
	clone.Name = CLICK_SOUND .. "_Instance"
	clone.Looped = false
	clone.PlayOnRemove = false
	clone.Parent = SoundService
	clone:Play()

	Debris:AddItem(clone, math.max(clone.TimeLength, 1) + 0.2)
end

local function Flash(label: TextLabel?)
	if not label or not label.Parent then
		return
	end

	local original = label.TextColor3
	label.TextColor3 = FLASH_COLOR

	TweenService:Create(
		label,
		TweenInfo.new(FLASH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextColor3 = original }
	):Play()
end

local function SetText(id: string, text: string)
	local label = Bloodline.labels[id]
	if label and label.Parent and label.Text ~= text then
		label.Text = text
	end
end

local function SetButtonsEnabled(enabled: boolean)
	local ui = Bloodline.RaceUi
	if not ui then
		return
	end

	for _, button in { ui.Angel, ui.Demon } do
		if button.Parent then
			button.Active = enabled
			button.AutoButtonColor = enabled
		end
	end
end

local function RefreshRaceUi()
	local ui = Bloodline.RaceUi
	if not ui or not ui.Frame.Parent then
		return
	end

	local needsChoice = BloodlineData.CanSelectRace(Bloodline.Tier, Bloodline.Race)

	ui.Frame.Visible = needsChoice
	SetButtonsEnabled(needsChoice and not Bloodline.Pending)
end

local function RefreshSkillUi(skillId: string?)
	for _, skill in SKILLS do
		if skillId and skill.Id ~= skillId then
			continue
		end

		local image = Bloodline.LockImages[skill.Id]
		if image and image.Parent then
			image.Visible = Player:GetAttribute(skill.Attribute) ~= true
		end
	end
end

local function ConnectSkillUi(skill): boolean
	if Bloodline.LockImages[skill.Id] and Bloodline.LockImages[skill.Id].Parent then
		RefreshSkillUi(skill.Id)
		return true
	end

	local image = ResolveLockImage(Bloodline.Root, skill.Frame)
		or ResolveLockImage(Bloodline.Gui, skill.Frame)

	if not image then
		return false
	end

	Bloodline.LockImages[skill.Id] = image
	RefreshSkillUi(skill.Id)
	return true
end

local function RequestRace(race: string)
	if Bloodline.Pending then
		return
	end
	if not BloodlineData.CanSelectRace(Bloodline.Tier, Bloodline.Race) then
		return
	end

	local now = os.clock()
	if (now - Bloodline.LastClick) < CLICK_COOLDOWN then
		return
	end
	Bloodline.LastClick = now

	local remote = EnsureRemote()
	if not remote then
		RefreshRaceUi()
		return
	end

	PlayClick()

	Bloodline.Pending = true
	SetButtonsEnabled(false)

	remote:FireServer(race)

	task.delay(CLICK_COOLDOWN, function()
		if Bloodline.Race == "" then
			Bloodline.Pending = false
			RefreshRaceUi()
		end
	end)
end

local function ConnectRaceUi(generation: number): boolean
	local ui = ResolveRaceUi(Bloodline.Root) or ResolveRaceUi(Bloodline.Gui)
	if not ui then
		return false
	end

	Bloodline.RaceUi = ui

	Track(ui.Angel.Activated:Connect(function()
		if generation ~= Bloodline.Generation then
			return
		end
		RequestRace("Angel")
	end))

	Track(ui.Demon.Activated:Connect(function()
		if generation ~= Bloodline.Generation then
			return
		end
		RequestRace("Demon")
	end))

	RefreshRaceUi()
	return true
end

local function ApplyBloodline(value: number)
	local newCount = math.max(0, math.floor(tonumber(value) or 0))

	Bloodline.Count = newCount
	SetText("Bloodline", BloodlineData.Format(newCount))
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

local function ApplyRace(value: any, animate: boolean)
	local race = BloodlineData.GetRace(value) or ""

	Bloodline.Race = race

	if race ~= "" then
		Bloodline.Pending = false
	end

	SetText("Race", race ~= "" and race or BloodlineData.NoRaceText)
	RefreshRaceUi()

	if animate and race ~= "" then
		Flash(Bloodline.labels.Race)
	end
end

local function ApplyTier(value: any)
	Bloodline.Tier = BloodlineData.GetTierIndex(value)
	RefreshRaceUi()
end

local function Apply(id: string, value: any, animate: boolean)
	if id == "Bloodline" then
		ApplyBloodline(value)
	elseif id == "Multiplier" then
		ApplyMultiplier(value, animate)
	elseif id == "Rank" then
		ApplyRank(value, animate)
	elseif id == "Race" then
		ApplyRace(value, animate)
	elseif id == "Tier" then
		ApplyTier(value)
	end
end

function Bloodline:Init()
	self.Generation += 1
	local generation = self.Generation

	task.spawn(function()
		local gui = PlayerGui:WaitForChild(GUI_NAME, STEP_TIMEOUT)
		if not gui or generation ~= self.Generation then
			return
		end

		local root = gui:WaitForChild(ROOT_FRAME, STEP_TIMEOUT)
		if not root or generation ~= self.Generation then
			return
		end

		self.Gui = gui
		self.Root = root
		self.Race = ""
		self.Tier = 1
		self.Count = 0
		self.Pending = false

		table.clear(self.LockImages)

		local required = 0
		local resolved = 0

		for _, target in TARGETS do
			if target.Paths then
				required += 1
			end
		end

		for _ = 1, MAX_RETRIES do
			if generation ~= self.Generation then
				return
			end

			resolved = 0
			table.clear(self.labels)

			for _, target in TARGETS do
				if not target.Paths then
					continue
				end

				local label = ResolveLabel(root, target)
				if label then
					self.labels[target.Id] = label
					resolved += 1
				end
			end

			if resolved == required then
				break
			end

			task.wait(RETRY_DELAY)
		end

		if not ConnectRaceUi(generation) then
			task.spawn(function()
				for _ = 1, MAX_RETRIES do
					task.wait(RETRY_DELAY)
					if generation ~= self.Generation then
						return
					end
					if ConnectRaceUi(generation) then
						return
					end
				end
			end)
		end

		for _, skill in SKILLS do
			if not ConnectSkillUi(skill) then
				task.spawn(function()
					for _ = 1, MAX_RETRIES do
						task.wait(RETRY_DELAY)
						if generation ~= self.Generation then
							return
						end
						if ConnectSkillUi(skill) then
							return
						end
					end
				end)
			end

			Track(Player:GetAttributeChangedSignal(skill.Attribute):Connect(function()
				if generation ~= self.Generation then
					return
				end
				RefreshSkillUi(skill.Id)
			end))
		end

		Track(Player:GetAttributeChangedSignal("BloodlineRace"):Connect(function()
			if generation ~= self.Generation then
				return
			end
			ApplyRace(Player:GetAttribute("BloodlineRace"), false)
		end))

		SetText("Bloodline", BloodlineData.Format(BloodlineData.Tiers[1].Start))
		SetText("Multiplier", BloodlineData.FormatMultiplier(BloodlineData.Tiers[1].Multiplier))
		SetText("Rank", BloodlineData.Tiers[1].Rank)
		SetText("Race", BloodlineData.NoRaceText)

		task.spawn(function()
			for _ = 1, MAX_RETRIES do
				if generation ~= self.Generation then
					return
				end

				local remote = FindRemote()
				if remote then
					self.Remote = remote
					return
				end

				task.wait(RETRY_DELAY)
			end
		end)

		local folder = Player:WaitForChild(STATS_FOLDER, STEP_TIMEOUT)
		if not folder or generation ~= self.Generation then
			return
		end

		for _, target in TARGETS do
			local stat = folder:WaitForChild(target.Stat, STEP_TIMEOUT)
			if not stat then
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

		RefreshRaceUi()
		RefreshSkillUi()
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
	table.clear(self.labels)
	table.clear(self.values)
	table.clear(self.LockImages)

	self.Count = 0
	self.Tier = 1
	self.Race = ""
	self.Gui = nil
	self.Root = nil
	self.RaceUi = nil
	self.Remote = nil
	self.Pending = false
end

return Bloodline