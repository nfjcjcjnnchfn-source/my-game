local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RaceConfig  = require(ReplicatedStorage:WaitForChild("RaceConfig"))
local RaceUtil    = require(ReplicatedStorage:WaitForChild("RaceUtil"))
local TrackConfig = require(ReplicatedStorage:WaitForChild("TrackConfig"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("RaceRemotes")

local AdminCommand    = Remotes:WaitForChild("AdminCommand")
local AdminLogRemote  = Remotes:WaitForChild("AdminLog")
local RaceStateUpdate = Remotes:WaitForChild("RaceStateUpdate")
local RaceListUpdate  = Remotes:WaitForChild("RaceListUpdate")
local SpectateRequest = Remotes:WaitForChild("SpectateRequest")
local SpectateUpdate  = Remotes:WaitForChild("SpectateUpdate")
local RequestRaceList = Remotes:WaitForChild("RequestRaceList")
local HasGamepassFunc = Remotes:WaitForChild("HasGamepass")

local IsAdmin, IsHost = false, false

for _, adminId in ipairs(RaceConfig.ADMIN_IDS) do
	if LocalPlayer.UserId == adminId then
		IsAdmin = true; IsHost = true
		break
	end
end

if not IsAdmin and RaceConfig.ADMIN_GROUP_ID > 0 then
	local ok, rank = pcall(function()
		return LocalPlayer:GetRankInGroup(RaceConfig.ADMIN_GROUP_ID)
	end)
	if ok and rank >= RaceConfig.ADMIN_GROUP_MIN_RANK then
		IsAdmin = true; IsHost = true
	end
end

local function buildAdminInterface()
	LocalPlayer:SetAttribute("MX_HasAdmin", true)

	local permissionLabel = IsAdmin and "FULL ADMIN" or "HOST"

	local Colors = RaceConfig.UI.COLORS

	local function Tween(instance, properties, duration)
		return TweenService:Create(instance,
			TweenInfo.new(duration or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			properties)
	end

	local function ApplyCorner(parent, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius or 6)
		c.Parent = parent
		return c
	end

	local function MakeLabel(props)
		local l = Instance.new("TextLabel")
		l.Name = props.Name or "Label"
		l.Size = props.Size or UDim2.new(1, 0, 1, 0)
		l.Position = props.Position or UDim2.new(0, 0, 0, 0)
		l.BackgroundTransparency = props.BgT or 1
		l.BackgroundColor3 = props.Bg or Colors.BACKGROUND_PRIMARY
		l.Text = props.Text or ""
		l.TextColor3 = props.TC or Colors.TEXT_PRIMARY
		l.TextScaled = true
		l.TextXAlignment = props.XA or Enum.TextXAlignment.Center
		l.Font = props.Font or Enum.Font.Gotham
		l.BorderSizePixel = 0
		l.Parent = props.Parent
		if props.BgT and props.BgT < 1 then ApplyCorner(l, props.Cr or 4) end
		return l
	end

	local function MakeButton(props)
		local b = Instance.new("TextButton")
		b.Name = props.Name or "Button"
		b.Size = props.Size or UDim2.new(0.2, 0, 0, 32)
		b.Position = props.Position or UDim2.new(0, 0, 0, 0)
		b.BackgroundColor3 = props.Bg or Colors.ACCENT_BLUE
		b.BorderSizePixel = 0
		b.Text = props.Text or "Button"
		b.TextColor3 = props.TC or Colors.TEXT_PRIMARY
		b.TextScaled = true
		b.Font = props.Font or Enum.Font.GothamBold
		b.Parent = props.Parent
		ApplyCorner(b, props.Cr or 6)
		return b
	end

	local function MakeFrame(props)
		local f = Instance.new("Frame")
		f.Name = props.Name or "Frame"
		f.Size = props.Size or UDim2.new(1, 0, 1, 0)
		f.Position = props.Position or UDim2.new(0, 0, 0, 0)
		f.BackgroundColor3 = props.Bg or Colors.BACKGROUND_PRIMARY
		f.BackgroundTransparency = props.BgT or 0
		f.BorderSizePixel = 0
		f.Visible = props.Vis ~= false
		f.Parent = props.Parent
		if (props.BgT or 0) < 1 then ApplyCorner(f, props.Cr or 8) end
		return f
	end

	local function MakeScroll(props)
		local s = Instance.new("ScrollingFrame")
		s.Name = props.Name or "Scroll"
		s.Size = props.Size or UDim2.new(1, 0, 1, 0)
		s.Position = props.Position or UDim2.new(0, 0, 0, 0)
		s.BackgroundColor3 = props.Bg or Colors.BACKGROUND_SECONDARY
		s.BackgroundTransparency = props.BgT or 0
		s.BorderSizePixel = 0
		s.ScrollBarThickness = 3
		s.CanvasSize = UDim2.new(0, 0, 0, 0)
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.Visible = props.Vis ~= false
		s.Parent = props.Parent
		ApplyCorner(s, props.Cr or 6)

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, props.Pad or 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = s

		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
		pad.Parent = s

		return s
	end

	local function ClearScrollContents(parent)
		for _, child in ipairs(parent:GetChildren()) do
			if not child:IsA("UIListLayout")
				and not child:IsA("UIPadding")
				and not child:IsA("UICorner") then
				child:Destroy()
			end
		end
	end

	local function MakeTextBox(props)
		local box = Instance.new("TextBox")
		box.Size = props.Size or UDim2.new(0.15, 0, 0.65, 0)
		box.Position = props.Position or UDim2.new(0, 0, 0, 0)
		box.BackgroundColor3 = props.Bg or Colors.BACKGROUND_PRIMARY
		box.BorderSizePixel = 0
		box.Text = props.Text or ""
		box.PlaceholderText = props.Placeholder or ""
		box.TextColor3 = props.TC or Colors.TEXT_PRIMARY
		box.PlaceholderColor3 = Colors.TEXT_MUTED
		box.TextScaled = true
		box.Font = props.Font or Enum.Font.GothamBold
		box.ClearTextOnFocus = props.ClearOnFocus ~= false
		box.Parent = props.Parent
		ApplyCorner(box, props.Cr or 4)
		return box
	end

	local AdminScreenGui = Instance.new("ScreenGui")
	AdminScreenGui.Name = "AdminGui_MX"
	AdminScreenGui.ResetOnSpawn = false
	AdminScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	AdminScreenGui.DisplayOrder = 100
	AdminScreenGui.Parent = PlayerGui

	local AdminToggleButton = MakeButton({
		Name = "AdminToggleButton",
		Size = UDim2.new(0, 110, 0, 36),
		Position = UDim2.new(0, 10, 0, 10),
		Bg = Color3.fromRGB(120, 40, 40),
		Text = "ADMIN",
		Font = Enum.Font.GothamBlack, Cr = 8, Parent = AdminScreenGui,
	})

	local AdminPanel = MakeFrame({
		Name = "AdminPanel",
		Size = UDim2.new(0, 420, 0.7, 0),
		Position = UDim2.new(0, 150, 0.15, 0),
		Bg = Color3.fromRGB(20, 20, 28),
		Vis = false, Cr = 12, Parent = AdminScreenGui,
	})
	AdminPanel.ClipsDescendants = true

	local TitleBar = MakeFrame({
		Size = UDim2.new(1, 0, 0, 36),
		Bg = Color3.fromRGB(120, 40, 40), Cr = 0, Parent = AdminPanel,
	})

	MakeLabel({
		Size = UDim2.new(0.75, 0, 1, 0),
		Position = UDim2.new(0.02, 0, 0, 0),
		Text = "ADMIN PANEL - " .. permissionLabel,
		TC = Colors.TEXT_PRIMARY, Font = Enum.Font.GothamBlack,
		XA = Enum.TextXAlignment.Left, Parent = TitleBar,
	})

	local PanelCloseButton = MakeButton({
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(1, -36, 0, 2),
		Bg = Colors.ACCENT_RED, Text = "X", Cr = 6, Parent = TitleBar,
	})

	local PanelMinimizeButton = MakeButton({
		Name = "PanelMinimizeButton",
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(1, -72, 0, 2),
		Bg = Color3.fromRGB(80, 80, 100), Text = "_", Cr = 6, Parent = TitleBar,
	})

	local _minimized = false
	local _originalPanelSize = AdminPanel.Size
	PanelMinimizeButton.MouseButton1Click:Connect(function()
		_minimized = not _minimized
		if _minimized then
			_originalPanelSize = AdminPanel.Size
			AdminPanel.Size = UDim2.new(0, 420, 0, 36)
			PanelMinimizeButton.Text = "+"
		else
			AdminPanel.Size = _originalPanelSize
			PanelMinimizeButton.Text = "_"
		end
	end)

	do
		local UserInputService = game:GetService("UserInputService")
		local dragging, dragStart, panelStart = false, nil, nil
		TitleBar.Active = true
		TitleBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				panelStart = AdminPanel.Position
			end
		end)
		TitleBar.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				AdminPanel.Position = UDim2.new(
					panelStart.X.Scale, panelStart.X.Offset + delta.X,
					panelStart.Y.Scale, panelStart.Y.Offset + delta.Y
				)
			end
		end)
	end

	local SubTabBar = MakeFrame({
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.new(0, 0, 0, 36),
		Bg = Color3.fromRGB(25, 25, 32), Cr = 0, Parent = AdminPanel,
	})

	local SUB_TAB_NAMES  = { "RACES", "COMMANDS", "LOG" }
	local SubTabButtons  = {}
	local SubTabContents = {}

	for i, tabName in ipairs(SUB_TAB_NAMES) do
		SubTabButtons[tabName] = MakeButton({
			Name = "SubTab_" .. tabName,
			Size = UDim2.new(1 / #SUB_TAB_NAMES, -3, 1, -4),
			Position = UDim2.new((i - 1) / #SUB_TAB_NAMES, 2, 0, 2),
			Bg = i == 1 and Colors.ACCENT_BLUE or Colors.BACKGROUND_TERTIARY,
			Text = tabName, Font = Enum.Font.GothamBold, Cr = 4, Parent = SubTabBar,
		})

		SubTabContents[tabName] = MakeFrame({
			Name = "SubContent_" .. tabName,
			Size = UDim2.new(1, -8, 1, -74),
			Position = UDim2.new(0, 4, 0, 70),
			BgT = 1, Vis = i == 1, Parent = AdminPanel,
		})
	end

	local AdminState = {
		PanelOpen        = false,
		CurrentSubTab    = "RACES",
		SelectedRaceId   = nil,
		SelectedRaceName = nil,
		CachedRaceList   = {},
		CachedRacers     = {},
		KickTargetUserId = nil,
		KickTargetName   = nil,
	}

	local function SwitchSubTab(tabName)
		AdminState.CurrentSubTab = tabName
		for name, content in pairs(SubTabContents) do
			content.Visible = (name == tabName)
		end
		for name, btn in pairs(SubTabButtons) do
			btn.BackgroundColor3 = (name == tabName) and Colors.ACCENT_BLUE or Colors.BACKGROUND_TERTIARY
		end
	end

	for tabName, btn in pairs(SubTabButtons) do
		btn.MouseButton1Click:Connect(function() SwitchSubTab(tabName) end)
	end

	local RefreshAdminRaceList

	local function ToggleAdminPanel()
		AdminState.PanelOpen = not AdminState.PanelOpen

		if AdminState.PanelOpen then
			AdminPanel.Visible = true
			AdminPanel.BackgroundTransparency = 1
			Tween(AdminPanel, { BackgroundTransparency = 0 }, 0.25):Play()
			task.spawn(RefreshAdminRaceList)
		else
			local fade = Tween(AdminPanel, { BackgroundTransparency = 1 }, 0.2)
			fade:Play()
			fade.Completed:Once(function() AdminPanel.Visible = false end)
		end
	end

	PanelCloseButton.MouseButton1Click:Connect(function()
		if AdminState.PanelOpen then ToggleAdminPanel() end
	end)

	AdminToggleButton.MouseButton1Click:Connect(ToggleAdminPanel)

	local RaceListScroll = MakeScroll({
		Name = "AdminRaceList",
		Size = UDim2.new(1, 0, 0.55, 0),
		Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.5, Pad = 4,
		Parent = SubTabContents["RACES"],
	})

	local SelectedRaceLabel = MakeLabel({
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.new(0, 0, 0.57, 0),
		Text = "Selected: None - click a race above",
		TC = Colors.TEXT_MUTED, Font = Enum.Font.GothamBold,
		XA = Enum.TextXAlignment.Left, Parent = SubTabContents["RACES"],
	})

	local RaceDetailScroll = MakeScroll({
		Name = "RaceDetail",
		Size = UDim2.new(1, 0, 0.38, 0),
		Position = UDim2.new(0, 0, 0.62, 0),
		Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.5, Pad = 3,
		Parent = SubTabContents["RACES"],
	})

	local function PopulateRaceDetail(raceInfo)
		ClearScrollContents(RaceDetailScroll)

		local details = {
			{ "Race ID",    raceInfo.RaceId },
			{ "Track",      raceInfo.TrackName or "?" },
			{ "Phase",      raceInfo.Phase or "?" },
			{ "Status",     raceInfo.Status or "?" },
			{ "Host",       raceInfo.Host or "SERVER" },
			{ "Host Type",  raceInfo.HostType or "?" },
			{ "Laps",       tostring(raceInfo.Laps or "?") },
			{ "Racers",     (raceInfo.RacerCount or 0) .. "/" .. (raceInfo.MaxRacers or 0) },
			{ "Password",   raceInfo.HasPassword and "Yes" or "No" },
		}

		for i, detail in ipairs(details) do
			local row = MakeFrame({
				Size = UDim2.new(1, -4, 0, 22),
				Bg = i % 2 == 0 and Colors.BACKGROUND_SECONDARY or Colors.BACKGROUND_TERTIARY,
				Cr = 3, Parent = RaceDetailScroll,
			})
			row.LayoutOrder = i

			MakeLabel({
				Size = UDim2.new(0.4, 0, 1, 0),
				Position = UDim2.new(0.02, 0, 0, 0),
				Text = detail[1], TC = Colors.TEXT_MUTED,
				Font = Enum.Font.Gotham,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})

			MakeLabel({
				Size = UDim2.new(0.55, 0, 1, 0),
				Position = UDim2.new(0.43, 0, 0, 0),
				Text = detail[2], TC = Colors.TEXT_PRIMARY,
				Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})
		end
	end

	RefreshAdminRaceList = function()
		ClearScrollContents(RaceListScroll)

		local ok, raceList = pcall(function() return RequestRaceList:InvokeServer() end)

		if not ok or not raceList then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 30), Text = "Failed to load race list",
				TC = Colors.ACCENT_RED, Font = Enum.Font.Gotham, Parent = RaceListScroll,
			})
			return
		end

		AdminState.CachedRaceList = raceList

		if #raceList == 0 then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 30), Text = "No active races",
				TC = Colors.TEXT_MUTED, Font = Enum.Font.Gotham, Parent = RaceListScroll,
			})
			return
		end

		for idx, raceInfo in ipairs(raceList) do
			local isSelected = AdminState.SelectedRaceId == raceInfo.RaceId

			local rowButton = MakeButton({
				Name = "Race_" .. raceInfo.RaceId,
				Size = UDim2.new(1, -4, 0, 40),
				Bg = isSelected and Colors.ACCENT_BLUE or Colors.BACKGROUND_TERTIARY,
				Text = (raceInfo.Host or "SERVER")
					.. "  |  " .. (raceInfo.TrackName or "?")
					.. "  |  " .. (raceInfo.Phase or "?")
					.. "  |  " .. (raceInfo.RacerCount or 0) .. "/" .. (raceInfo.MaxRacers or 0),
				Font = Enum.Font.Gotham, Cr = 4, Parent = RaceListScroll,
			})
			rowButton.LayoutOrder = idx
			rowButton.TextXAlignment = Enum.TextXAlignment.Left

			local leftPad = Instance.new("UIPadding")
			leftPad.PaddingLeft = UDim.new(0, 8)
			leftPad.Parent = rowButton

			rowButton.MouseButton1Click:Connect(function()
				AdminState.SelectedRaceId   = raceInfo.RaceId
				AdminState.SelectedRaceName = raceInfo.TrackName

				SelectedRaceLabel.Text = "Selected: " .. (raceInfo.TrackName or "?")
					.. "  (" .. raceInfo.RaceId:sub(1, 16) .. "...)"
				SelectedRaceLabel.TextColor3 = Colors.ACCENT_GREEN

				for _, child in ipairs(RaceListScroll:GetChildren()) do
					if child:IsA("TextButton") then
						child.BackgroundColor3 = child.Name == "Race_" .. raceInfo.RaceId
							and Colors.ACCENT_BLUE or Colors.BACKGROUND_TERTIARY
					end
				end

				PopulateRaceDetail(raceInfo)
			end)
		end
	end

	RaceListUpdate.OnClientEvent:Connect(function()
		if AdminState.PanelOpen and AdminState.CurrentSubTab == "RACES" then
			RefreshAdminRaceList()
		end
	end)

	local CommandsScroll = MakeScroll({
		Size = UDim2.new(1, 0, 0.75, 0),
		Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.5, Pad = 4,
		Parent = SubTabContents["COMMANDS"],
	})

	local CommandStatusLabel = MakeLabel({
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.new(0, 0, 0.77, 0),
		Text = "", TC = Colors.TEXT_MUTED,
		Font = Enum.Font.GothamBold, Parent = SubTabContents["COMMANDS"],
	})

	local KickTargetLabel = MakeLabel({
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.new(0, 0, 0.82, 0),
		Text = "Kick Target: none selected",
		TC = Colors.TEXT_MUTED, Font = Enum.Font.Gotham,
		Parent = SubTabContents["COMMANDS"],
	})

	local function ShowCommandStatus(text, color, duration)
		CommandStatusLabel.Text = text
		CommandStatusLabel.TextColor3 = color or Colors.TEXT_PRIMARY
		task.delay(duration or 4, function()
			if CommandStatusLabel.Text == text then CommandStatusLabel.Text = "" end
		end)
	end

	local function SendAdminCommand(commandId, extraData)
		local payload = extraData or {}
		payload.Command = commandId
		payload.RaceId  = AdminState.SelectedRaceId
		AdminCommand:FireServer(payload)
		ShowCommandStatus("Sent: " .. commandId, Colors.CUT_WARNING)
	end

	local function NeedsRaceSelected()
		if not AdminState.SelectedRaceId then
			ShowCommandStatus("Select a race first (Races tab)", Colors.ACCENT_RED)
			return true
		end
		return false
	end

	local KickPickerFrame = MakeFrame({
		Name = "KickPicker",
		Size = UDim2.new(0, 220, 0, 240),
		Position = UDim2.new(0, 440, 0.3, 0),
		Bg = Color3.fromRGB(20, 20, 28),
		Vis = false, Cr = 8, Parent = AdminScreenGui,
	})

	MakeLabel({
		Size = UDim2.new(1, -8, 0, 28),
		Position = UDim2.new(0, 4, 0, 4),
		Text = "Pick racer to kick",
		TC = Colors.TEXT_PRIMARY, Font = Enum.Font.GothamBold,
		Parent = KickPickerFrame,
	})

	local KickPickerScroll = MakeScroll({
		Size = UDim2.new(1, -8, 1, -68),
		Position = UDim2.new(0, 4, 0, 32),
		Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.3, Pad = 2,
		Parent = KickPickerFrame,
	})

	MakeButton({
		Size = UDim2.new(1, -8, 0, 28),
		Position = UDim2.new(0, 4, 1, -32),
		Bg = Colors.ACCENT_RED, Text = "Cancel", Cr = 4, Parent = KickPickerFrame,
	}).MouseButton1Click:Connect(function()
		KickPickerFrame.Visible = false
	end)

	local function PopulateKickPicker(racers)
		ClearScrollContents(KickPickerScroll)

		if not racers or #racers == 0 then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 24),
				Text = "No racers in race", TC = Colors.TEXT_MUTED,
				Font = Enum.Font.Gotham, Parent = KickPickerScroll,
			})
			return
		end

		for idx, racer in ipairs(racers) do
			local btn = MakeButton({
				Size = UDim2.new(1, -4, 0, 28),
				Bg = Colors.BACKGROUND_TERTIARY, Text = racer.Name,
				Font = Enum.Font.Gotham, Cr = 4, Parent = KickPickerScroll,
			})
			btn.LayoutOrder = idx

			btn.MouseButton1Click:Connect(function()
				AdminState.KickTargetUserId = racer.UserId
				AdminState.KickTargetName   = racer.Name
				KickTargetLabel.Text = "Kick Target: " .. racer.Name
				KickTargetLabel.TextColor3 = Colors.CUT_WARNING
				KickPickerFrame.Visible = false
				ShowCommandStatus("Target selected: " .. racer.Name .. " - click Kick again to confirm",
					Colors.ACCENT_GREEN, 5)
			end)
		end
	end

	local function OpenKickPicker()
		if NeedsRaceSelected() then return end
		KickPickerFrame.Visible = true
		ClearScrollContents(KickPickerScroll)
		MakeLabel({
			Size = UDim2.new(1, 0, 0, 24),
			Text = "Loading racers...", TC = Colors.TEXT_MUTED,
			Font = Enum.Font.Gotham, Parent = KickPickerScroll,
		})
		SpectateRequest:FireServer({ RaceId = AdminState.SelectedRaceId, Action = "GET_RACERS" })
	end

	SpectateUpdate.OnClientEvent:Connect(function(data)
		if data and data.RacerList and KickPickerFrame.Visible then
			AdminState.CachedRacers = data.RacerList
			PopulateKickPicker(data.RacerList)
		end
	end)

	local function BuildCommandButtons()
		ClearScrollContents(CommandsScroll)

		local cmdDefs = {
			{ Id = "FORCE_START",     Label = "FORCE START",       Color = Colors.ACCENT_GREEN, NeedsRace = true,  AdminOnly = false,
				Description = "Skip intermission and begin gate selection immediately." },
			{ Id = "FORCE_END",       Label = "FORCE END RACE",    Color = Colors.ACCENT_RED,   NeedsRace = true,  AdminOnly = false,
				Description = "Immediately end the race and display results." },
			{ Id = "PAUSE",           Label = "PAUSE RACE",        Color = Colors.CUT_WARNING,  NeedsRace = true,  AdminOnly = false,
				Description = "Pause the race and lock all racer controls." },
			{ Id = "RESUME",          Label = "RESUME RACE",       Color = Colors.ACCENT_GREEN, NeedsRace = true,  AdminOnly = false,
				Description = "Resume a paused race." },
			{ Id = "RESTART",         Label = "RESTART RACE",      Color = Colors.CUT_WARNING,  NeedsRace = true,  AdminOnly = false,
				Description = "Cancel and restart the race from intermission." },
			{ Id = "KICK_RACER",      Label = "KICK RACER",        Color = Colors.ACCENT_RED,   NeedsRace = true,  AdminOnly = false, IsKick = true,
				Description = "Click to pick a racer to kick (DNF if racing)." },
			{ Id = "FORCE_GATE_DROP", Label = "FORCE GATE DROP",   Color = Colors.CUT_WARNING,  NeedsRace = true,  AdminOnly = true,
				Description = "Skip countdown and drop gates immediately (admin only)." },
			{ Id = "CREATE_RACE",     Label = "CREATE SERVER RACE", Color = Colors.ACCENT_BLUE,  NeedsRace = false, AdminOnly = true, IsCreate = true,
				Description = "Create a new server-hosted race on the first enabled track." },
		}

		for idx, cmd in ipairs(cmdDefs) do
			if cmd.AdminOnly and not IsAdmin then continue end

			local btn = MakeButton({
				Name = "Cmd_" .. cmd.Id,
				Size = UDim2.new(1, -4, 0, 42),
				Bg = cmd.Color, Text = cmd.Label,
				Font = Enum.Font.GothamBold, Cr = 6, Parent = CommandsScroll,
			})
			btn.LayoutOrder = idx

			local desc = Instance.new("TextLabel")
			desc.Size = UDim2.new(1, -8, 0, 14)
			desc.Position = UDim2.new(0, 4, 1, -16)
			desc.BackgroundTransparency = 1
			desc.Text = cmd.Description
			desc.TextColor3 = Color3.fromRGB(200, 200, 200)
			desc.TextSize = 11
			desc.Font = Enum.Font.Gotham
			desc.TextXAlignment = Enum.TextXAlignment.Left
			desc.TextTransparency = 0.3
			desc.Parent = btn

			btn.MouseButton1Click:Connect(function()
				if cmd.NeedsRace and NeedsRaceSelected() then return end

				if cmd.IsKick then
					if AdminState.KickTargetUserId then
						SendAdminCommand("KICK_RACER", { TargetUserId = AdminState.KickTargetUserId })
						AdminState.KickTargetUserId = nil
						AdminState.KickTargetName   = nil
						KickTargetLabel.Text = "Kick Target: none selected"
						KickTargetLabel.TextColor3 = Colors.TEXT_MUTED
					else
						OpenKickPicker()
					end
					return
				end

				if cmd.IsCreate then
					local tracks = TrackConfig.GetEnabledTracks()
					if #tracks > 0 then
						SendAdminCommand(cmd.Id, {
							TrackId = tracks[1].Id,
							Laps = tracks[1].DefaultLaps,
							MaxRacers = tracks[1].MaxRacers,
						})
					else
						ShowCommandStatus("No enabled tracks found in TrackConfig", Colors.ACCENT_RED)
					end
					return
				end

				SendAdminCommand(cmd.Id)
			end)
		end

		local layoutIndex = #cmdDefs + 1

		local lapsRow = MakeFrame({
			Size = UDim2.new(1, -4, 0, 42),
			Bg = Colors.BACKGROUND_TERTIARY, Cr = 6, Parent = CommandsScroll,
		})
		lapsRow.LayoutOrder = layoutIndex
		layoutIndex += 1

		MakeLabel({
			Size = UDim2.new(0.48, 0, 1, 0),
			Position = UDim2.new(0.02, 0, 0, 0),
			Text = "Change Laps:", TC = Colors.TEXT_SECONDARY,
			Font = Enum.Font.GothamBold,
			XA = Enum.TextXAlignment.Left, Parent = lapsRow,
		})

		local lapsInput = MakeTextBox({
			Size = UDim2.new(0.15, 0, 0.65, 0),
			Position = UDim2.new(0.53, 0, 0.175, 0),
			Text = "3", Cr = 4, Parent = lapsRow,
		})

		MakeButton({
			Size = UDim2.new(0.22, 0, 0.65, 0),
			Position = UDim2.new(0.72, 0, 0.175, 0),
			Bg = Colors.ACCENT_BLUE, Text = "SET", Cr = 4, Parent = lapsRow,
		}).MouseButton1Click:Connect(function()
			if NeedsRaceSelected() then return end
			local n = tonumber(lapsInput.Text)
			if not n or n < RaceConfig.LIMITS.MIN_LAPS or n > RaceConfig.LIMITS.MAX_LAPS then
				ShowCommandStatus("Invalid lap count (1-99)", Colors.ACCENT_RED)
				return
			end
			SendAdminCommand("CHANGE_LAPS", { Value = math.floor(n) })
		end)

		local limitRow = MakeFrame({
			Size = UDim2.new(1, -4, 0, 42),
			Bg = Colors.BACKGROUND_TERTIARY, Cr = 6, Parent = CommandsScroll,
		})
		limitRow.LayoutOrder = layoutIndex
		layoutIndex += 1

		MakeLabel({
			Size = UDim2.new(0.48, 0, 1, 0),
			Position = UDim2.new(0.02, 0, 0, 0),
			Text = "Change Racer Limit:", TC = Colors.TEXT_SECONDARY,
			Font = Enum.Font.GothamBold,
			XA = Enum.TextXAlignment.Left, Parent = limitRow,
		})

		local limitInput = MakeTextBox({
			Size = UDim2.new(0.15, 0, 0.65, 0),
			Position = UDim2.new(0.53, 0, 0.175, 0),
			Text = "8", Cr = 4, Parent = limitRow,
		})

		MakeButton({
			Size = UDim2.new(0.22, 0, 0.65, 0),
			Position = UDim2.new(0.72, 0, 0.175, 0),
			Bg = Colors.ACCENT_BLUE, Text = "SET", Cr = 4, Parent = limitRow,
		}).MouseButton1Click:Connect(function()
			if NeedsRaceSelected() then return end
			local n = tonumber(limitInput.Text)
			if not n or n < RaceConfig.LIMITS.MIN_RACERS or n > RaceConfig.LIMITS.MAX_RACERS then
				ShowCommandStatus("Invalid racer limit (1-40)", Colors.ACCENT_RED)
				return
			end
			SendAdminCommand("CHANGE_RACER_LIMIT", { Value = math.floor(n) })
		end)

		local trackRow = MakeFrame({
			Size = UDim2.new(1, -4, 0, 42),
			Bg = Colors.BACKGROUND_TERTIARY, Cr = 6, Parent = CommandsScroll,
		})
		trackRow.LayoutOrder = layoutIndex
		layoutIndex += 1

		MakeLabel({
			Size = UDim2.new(0.35, 0, 1, 0),
			Position = UDim2.new(0.02, 0, 0, 0),
			Text = "Change Track:", TC = Colors.TEXT_SECONDARY,
			Font = Enum.Font.GothamBold,
			XA = Enum.TextXAlignment.Left, Parent = trackRow,
		})

		local trackBtn = MakeButton({
			Size = UDim2.new(0.4, 0, 0.65, 0),
			Position = UDim2.new(0.39, 0, 0.175, 0),
			Bg = Colors.BACKGROUND_PRIMARY, Text = "Pick track",
			Font = Enum.Font.Gotham, Cr = 4, Parent = trackRow,
		})

		local trackDropdown = MakeScroll({
			Size = UDim2.new(0, 200, 0, 150),
			Position = UDim2.new(0.39, 0, 0.175, 0) + UDim2.new(0, 0, 0, 30),
			Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.1, Pad = 2,
			Vis = false, Cr = 4, Parent = AdminScreenGui,
		})

		local selectedTrackId = nil

		trackBtn.MouseButton1Click:Connect(function()
			if trackDropdown.Visible then
				trackDropdown.Visible = false
				return
			end
			ClearScrollContents(trackDropdown)
			local tracks = TrackConfig.GetEnabledTracks()
			for tIdx, track in ipairs(tracks) do
				local tBtn = MakeButton({
					Size = UDim2.new(1, -4, 0, 26),
					Bg = Colors.BACKGROUND_TERTIARY, Text = track.DisplayName,
					Font = Enum.Font.Gotham, Cr = 3, Parent = trackDropdown,
				})
				tBtn.LayoutOrder = tIdx
				tBtn.MouseButton1Click:Connect(function()
					selectedTrackId = track.Id
					trackBtn.Text = track.DisplayName
					trackDropdown.Visible = false
				end)
			end

			local panelPos = AdminPanel.AbsolutePosition
			local rowPos = trackRow.AbsolutePosition
			trackDropdown.Position = UDim2.new(0, rowPos.X + 168, 0, rowPos.Y + 32)
			trackDropdown.Visible = true
		end)

		MakeButton({
			Size = UDim2.new(0.18, 0, 0.65, 0),
			Position = UDim2.new(0.81, 0, 0.175, 0),
			Bg = Colors.ACCENT_BLUE, Text = "SET", Cr = 4, Parent = trackRow,
		}).MouseButton1Click:Connect(function()
			if NeedsRaceSelected() then return end
			if not selectedTrackId then
				ShowCommandStatus("Pick a track from the dropdown first", Colors.ACCENT_RED)
				return
			end
			SendAdminCommand("CHANGE_TRACK", { TrackId = selectedTrackId })
		end)

		if IsAdmin then
			local tpRow = MakeFrame({
				Size = UDim2.new(1, -4, 0, 42),
				Bg = Colors.BACKGROUND_TERTIARY, Cr = 6, Parent = CommandsScroll,
			})
			tpRow.LayoutOrder = layoutIndex
			layoutIndex += 1

			MakeLabel({
				Size = UDim2.new(0.48, 0, 1, 0),
				Position = UDim2.new(0.02, 0, 0, 0),
				Text = "Teleport to Checkpoint #:",
				TC = Colors.TEXT_SECONDARY, Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Left, Parent = tpRow,
			})

			local cpInput = MakeTextBox({
				Size = UDim2.new(0.15, 0, 0.65, 0),
				Position = UDim2.new(0.53, 0, 0.175, 0),
				Text = "1", Cr = 4, Parent = tpRow,
			})

			MakeButton({
				Size = UDim2.new(0.22, 0, 0.65, 0),
				Position = UDim2.new(0.72, 0, 0.175, 0),
				Bg = Colors.ACCENT_BLUE, Text = "GO", Cr = 4, Parent = tpRow,
			}).MouseButton1Click:Connect(function()
				if NeedsRaceSelected() then return end
				local n = tonumber(cpInput.Text)
				if not n or n < 1 then
					ShowCommandStatus("Enter a valid checkpoint number", Colors.ACCENT_RED)
					return
				end
				SendAdminCommand("TELEPORT_TO_CHECKPOINT", { CheckpointIndex = n })
			end)
		end
	end

	BuildCommandButtons()

	RaceStateUpdate.OnClientEvent:Connect(function(data)
		if not data then return end
		if data.Event == "ADMIN_CONFIRMED" then
			ShowCommandStatus((data.Command or "Command") .. " executed", Colors.ACCENT_GREEN)
		elseif data.Event == "ADMIN_DENIED" then
			ShowCommandStatus(data.Reason or "Permission denied", Colors.ACCENT_RED)
		end
	end)

	local LogScroll = MakeScroll({
		Size = UDim2.new(1, 0, 0.85, 0),
		Bg = Colors.BACKGROUND_SECONDARY, BgT = 0.5, Pad = 3,
		Parent = SubTabContents["LOG"],
	})

	MakeButton({
		Size = UDim2.new(0.3, 0, 0, 30),
		Position = UDim2.new(0.35, 0, 0.88, 0),
		Bg = Colors.ACCENT_BLUE, Text = "REFRESH LOG", Cr = 6,
		Parent = SubTabContents["LOG"],
	}).MouseButton1Click:Connect(function()
		ClearScrollContents(LogScroll)

		MakeLabel({
			Size = UDim2.new(1, 0, 0, 24), Text = "Loading log...",
			TC = Colors.TEXT_MUTED, Font = Enum.Font.Gotham, Parent = LogScroll,
		})

		AdminCommand:FireServer({ Command = "GET_LOG", Count = 30 })
	end)

	AdminLogRemote.OnClientEvent:Connect(function(entries)
		ClearScrollContents(LogScroll)

		if not entries or #entries == 0 then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 24), Text = "No log entries yet",
				TC = Colors.TEXT_MUTED, Font = Enum.Font.Gotham, Parent = LogScroll,
			})
			return
		end

		for reverseIdx = #entries, 1, -1 do
			local entry      = entries[reverseIdx]
			local displayIdx = #entries - reverseIdx + 1

			local row = MakeFrame({
				Name = "Log_" .. displayIdx,
				Size = UDim2.new(1, -4, 0, 44),
				Bg = displayIdx % 2 == 0 and Colors.BACKGROUND_SECONDARY or Colors.BACKGROUND_TERTIARY,
				Cr = 4, Parent = LogScroll,
			})
			row.LayoutOrder = displayIdx

			MakeLabel({
				Size = UDim2.new(1, 0, 0.45, 0),
				Position = UDim2.new(0.02, 0, 0, 0),
				Text = (entry.DateTime or "?") .. "  -  " .. (entry.AdminName or "?"),
				TC = Colors.TEXT_MUTED, Font = Enum.Font.Gotham,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})

			local cmdText = entry.Command or "?"
			if entry.TargetName then cmdText = cmdText .. " -> " .. entry.TargetName end
			if entry.Result and entry.Result ~= "OK" then
				cmdText = cmdText .. "  [" .. entry.Result .. "]"
			end

			local resultColor = entry.Result == "OK" and Colors.ACCENT_GREEN
				or (entry.Result and Colors.ACCENT_RED or Colors.TEXT_PRIMARY)

			MakeLabel({
				Size = UDim2.new(1, 0, 0.5, 0),
				Position = UDim2.new(0.02, 0, 0.45, 0),
				Text = cmdText, TC = resultColor,
				Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})
		end
	end)
end

if IsAdmin or IsHost then
	buildAdminInterface()
else
	task.spawn(function()
		local ok, hasPass = pcall(function()
			return HasGamepassFunc:InvokeServer()
		end)
		if ok and hasPass then
			IsHost = true
			buildAdminInterface()
		end
	end)
end
