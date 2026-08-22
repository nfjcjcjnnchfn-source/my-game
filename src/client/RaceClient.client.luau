
print("[RaceClient] BUILD 2026-06-03.1")
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local SoundService       = game:GetService("SoundService")
local UserInputService   = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")

local RaceConfig  = require(ReplicatedStorage:WaitForChild("RaceConfig"))
local RaceUtil    = require(ReplicatedStorage:WaitForChild("RaceUtil"))
local TrackConfig = require(ReplicatedStorage:WaitForChild("TrackConfig"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")
local Camera      = workspace.CurrentCamera

local Remotes = ReplicatedStorage:WaitForChild("RaceRemotes")

local JoinRaceEvent      = Remotes:WaitForChild("JoinRace")
local LeaveRaceEvent     = Remotes:WaitForChild("LeaveRace")
local SelectGateEvent    = Remotes:WaitForChild("SelectGate")
local RetryRaceEvent     = Remotes:WaitForChild("RetryRace")
local RaceStateUpdate    = Remotes:WaitForChild("RaceStateUpdate")
local CountdownUpdate    = Remotes:WaitForChild("CountdownUpdate")
local LapUpdate          = Remotes:WaitForChild("LapUpdate")
local PositionUpdate     = Remotes:WaitForChild("PositionUpdate")
local PenaltyNotify      = Remotes:WaitForChild("PenaltyNotify")
local RaceFinishedEvent  = Remotes:WaitForChild("RaceFinished")
local SpectateRequest    = Remotes:WaitForChild("SpectateRequest")
local SpectateUpdate     = Remotes:WaitForChild("SpectateUpdate")
local GateDropped        = Remotes:WaitForChild("GateDropped")
local RacePhaseUpdate    = Remotes:WaitForChild("RacePhaseUpdate")
local LastLapNotify      = Remotes:WaitForChild("LastLapNotify")
local FalseStartNotify   = Remotes:WaitForChild("FalseStartNotify")
local CutWarning         = Remotes:WaitForChild("CutWarning")
local DNFNotify          = Remotes:WaitForChild("DNFNotify")
local RaceListUpdate     = Remotes:WaitForChild("RaceListUpdate")
local VisibilityUpdate   = Remotes:WaitForChild("VisibilityUpdate")
local PersonalBestNotify = Remotes:WaitForChild("PersonalBestNotify")
local HostCommand        = Remotes:WaitForChild("HostCommand")

local RequestRaceList     = Remotes:WaitForChild("RequestRaceList")
local RequestStats        = Remotes:WaitForChild("RequestStats")
local RequestHostRace     = Remotes:WaitForChild("RequestHostRace")
local RequestGlobalLB     = Remotes:WaitForChild("RequestGlobalLeaderboard")
local RequestTrackRecords = Remotes:WaitForChild("RequestTrackRecords")
local HasGamepassFunc     = Remotes:WaitForChild("HasGamepass")

print("[MX-DEBUG] [RaceClient] Remotes loaded")

local State = {
	RaceId     = nil,
	Phase      = nil,
	IsRacing   = false,
	IsSpec     = false,
	IsFin      = false,
	IsDNF      = false,
	Locked     = false,
	Lap        = 0,
	TotalLaps  = 0,
	Pos        = 0,
	TotalR     = 0,
	StartTime  = 0,
	BestLap    = nil,
	Gate       = nil,
	SpecTarget = nil,
	SpecRacers = {},
	FreeCam    = false,
	HubOpen    = false,
	Tab        = "RACES",
	HasHost    = false,
	HostUserId = nil,
	Hidden     = {},
	VisibilityActive = false,
	LastRaceBikes = nil,
	RacerIds   = {},
	OrgCamType = nil,
	OrgCamSub  = nil,

	LastRetryTick = 0,
	LastSpectateClickTick = 0,
	PickerOpen = false,
	_pendingWaitingForHost = false,
	LastGapByUserId = {},
}

local Sounds = {}

local function CreateSound(name, assetId)
	if not assetId or assetId == "" or assetId == "rbxassetid://0" then return end
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Volume, s.Parent = "MX_" .. name, assetId, 0.8, SoundService
	Sounds[name] = s
end

local function PlaySound(name)
	local s = Sounds[name]
	if s then s:Play() end
end

CreateSound("Beep",         RaceConfig.SOUNDS.COUNTDOWN_BEEP)
CreateSound("Gate",         RaceConfig.SOUNDS.GATE_DROP)
CreateSound("LastLap",      RaceConfig.SOUNDS.LAST_LAP)
CreateSound("Finish",       RaceConfig.SOUNDS.RACE_FINISH)
CreateSound("Cut",          RaceConfig.SOUNDS.CUT_WARNING)
CreateSound("FalseStart",   RaceConfig.SOUNDS.FALSE_START)
CreateSound("Checkpoint",   RaceConfig.SOUNDS.CHECKPOINT_HIT)
CreateSound("Lap",          RaceConfig.SOUNDS.LAP_COMPLETE)
CreateSound("PersonalBest", RaceConfig.SOUNDS.PERSONAL_BEST)
CreateSound("DnfAlert",     RaceConfig.SOUNDS.DNF_ALERT)

local Colors = RaceConfig.UI.COLORS

local CLR_BG_PRIMARY    = Colors.BACKGROUND_PRIMARY
local CLR_BG_SECONDARY  = Colors.BACKGROUND_SECONDARY
local CLR_BG_TERTIARY   = Colors.BACKGROUND_TERTIARY
local CLR_TEXT_PRIMARY  = Colors.TEXT_PRIMARY
local CLR_TEXT_SECOND   = Colors.TEXT_SECONDARY
local CLR_TEXT_MUTED    = Colors.TEXT_MUTED
local CLR_GOLD          = Colors.GOLD
local CLR_SILVER        = Colors.SILVER
local CLR_BRONZE        = Colors.BRONZE
local CLR_ACCENT_BLUE   = Colors.ACCENT_BLUE
local CLR_ACCENT_GREEN  = Colors.ACCENT_GREEN
local CLR_ACCENT_RED    = Colors.ACCENT_RED
local CLR_IMPROVING     = Colors.IMPROVING
local CLR_FALLING       = Colors.FALLING

local function Tween(instance, properties, duration, style, direction)
	return TweenService:Create(instance,
		TweenInfo.new(duration or 0.3,
			style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out),
		properties)
end

local function ClearChildren(parent, keepClasses)
	keepClasses = keepClasses or {}
	for _, child in ipairs(parent:GetChildren()) do
		if not keepClasses[child.ClassName] then child:Destroy() end
	end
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
	l.BackgroundColor3 = props.Bg or CLR_BG_PRIMARY
	l.Text = props.Text or ""
	l.TextColor3 = props.TC or CLR_TEXT_PRIMARY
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
	b.Size = props.Size or UDim2.new(0.2, 0, 0.08, 0)
	b.Position = props.Position or UDim2.new(0, 0, 0, 0)
	b.BackgroundColor3 = props.Bg or CLR_ACCENT_BLUE
	b.BorderSizePixel = 0
	b.Text = props.Text or "Button"
	b.TextColor3 = props.TC or CLR_TEXT_PRIMARY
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
	f.BackgroundColor3 = props.Bg or CLR_BG_PRIMARY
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
	s.BackgroundColor3 = props.Bg or CLR_BG_SECONDARY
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

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RaceGui_MX"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
ScreenGui.Parent = PlayerGui

local UI = {}
UI.PhaseBanner = MakeFrame({
	Name = "PhaseBanner",
	Size = UDim2.new(0, 200, 0, 28),
	Position = UDim2.new(0.5, -100, 0, 4),
	Bg = Color3.fromRGB(20, 20, 28), BgT = 0.15,
	Vis = false, Cr = 6, Parent = ScreenGui,
})

UI.PhaseBannerLabel = MakeLabel({
	Size = UDim2.new(1, 0, 1, 0),
	Text = "", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBlack, Parent = UI.PhaseBanner,
})

local HubButton = MakeButton({
	Name = "HubButton",
	Size = UDim2.new(0, 130, 0, 40),
	Position = UDim2.new(0, 10, 1, -60),
	Bg = CLR_ACCENT_RED, Text = "RACE HUB",
	Font = Enum.Font.GothamBlack, Cr = 10, Parent = ScreenGui,
})
HubButton.Visible = false

local HubPanel = MakeFrame({
	Name = "HubPanel",
	Size = UDim2.new(0.6, 0, 0.7, 0),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Vis = false, Cr = 12, Parent = ScreenGui,
})
HubPanel.AnchorPoint = Vector2.new(0.5, 0.5)

do
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.4
	aspect.AspectType = Enum.AspectType.ScaleWithParentSize
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = HubPanel

	local sc = Instance.new("UISizeConstraint")
	sc.MinSize, sc.MaxSize = Vector2.new(320, 240), Vector2.new(900, 650)
	sc.Parent = HubPanel
end

local HubTitleBar = MakeFrame({
	Size = UDim2.new(1, 0, 0, 40),
	Bg = Color3.fromRGB(20, 20, 28), Cr = 0, Parent = HubPanel,
})

MakeLabel({
	Size = UDim2.new(0.6, 0, 1, 0),
	Position = UDim2.new(0.02, 0, 0, 0),
	Text = "PROJECT MX  -  RACE HUB",
	TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack,
	XA = Enum.TextXAlignment.Left, Parent = HubTitleBar,
})

local HubCloseButton = MakeButton({
	Size = UDim2.new(0, 36, 0, 36),
	Position = UDim2.new(1, -40, 0, 2),
	Bg = CLR_ACCENT_RED, Text = "X", Cr = 6, Parent = HubTitleBar,
})

local TabBar = MakeFrame({
	Size = UDim2.new(1, 0, 0, 32),
	Position = UDim2.new(0, 0, 0, 40),
	Bg = Color3.fromRGB(28, 28, 36), Cr = 0, Parent = HubPanel,
})

local TAB_NAMES   = { "RACES", "STATS", "LEADERBOARD", "RECORDS", "HOST" }
local TabButtons  = {}
local TabContents = {}

for i, tabName in ipairs(TAB_NAMES) do
	TabButtons[tabName] = MakeButton({
		Name = "Tab_" .. tabName,
		Size = UDim2.new(1 / #TAB_NAMES, -4, 1, -4),
		Position = UDim2.new((i - 1) / #TAB_NAMES, 2, 0, 2),
		Bg = i == 1 and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
		Text = tabName, Font = Enum.Font.GothamBold, Cr = 4, Parent = TabBar,
	})

	TabContents[tabName] = MakeFrame({
		Name = "Content_" .. tabName,
		Size = UDim2.new(1, -8, 1, -80),
		Position = UDim2.new(0, 4, 0, 76),
		BgT = 1, Vis = i == 1, Parent = HubPanel,
	})
end

local HUD = MakeFrame({
	Name = "HUD", Size = UDim2.new(1, 0, 1, 0),
	BgT = 1, Vis = false, Parent = ScreenGui,
})

local PositionDisplay = MakeLabel({
	Name = "Position",
	Size = UDim2.new(0, 80, 0, 50),
	Position = UDim2.new(0, 15, 0, 10),
	Text = "-", TC = CLR_GOLD,
	Font = Enum.Font.GothamBlack, Parent = HUD,
})
PositionDisplay.Position = LocalPlayer:GetAttribute("MX_HasAdmin") and UDim2.new(0, 15, 0, 56) or UDim2.new(0, 15, 0, 10)
LocalPlayer:GetAttributeChangedSignal("MX_HasAdmin"):Connect(function()
	PositionDisplay.Position = LocalPlayer:GetAttribute("MX_HasAdmin") and UDim2.new(0, 15, 0, 56) or UDim2.new(0, 15, 0, 10)
end)

local TimerLabel = MakeLabel({
	Size = UDim2.new(0, 150, 0, 28),
	Position = UDim2.new(1, -10, 0, 8),
	Text = "0:00.000", TC = CLR_TEXT_SECOND,
	Font = Enum.Font.Gotham, Bg = CLR_BG_PRIMARY,
	BgT = 0.5, Cr = 4, Parent = HUD,
})
TimerLabel.AnchorPoint = Vector2.new(1, 0)

local BestLapLabel = MakeLabel({
	Size = UDim2.new(0, 150, 0, 22),
	Position = UDim2.new(1, -10, 0, 40),
	Text = "Best: -", TC = CLR_TEXT_MUTED,
	Font = Enum.Font.Gotham, Parent = HUD,
})
BestLapLabel.AnchorPoint = Vector2.new(1, 0)

local CurrentLapLabel = MakeLabel({
	Size = UDim2.new(0, 150, 0, 22),
	Position = UDim2.new(1, -10, 0, 66),
	Text = "Lap: 0:00.000", TC = CLR_TEXT_SECOND,
	Font = Enum.Font.Gotham, Parent = HUD,
})
CurrentLapLabel.AnchorPoint = Vector2.new(1, 0)

UI.CheckpointBg = MakeFrame({
	Size = UDim2.new(0, 140, 0, 6),
	Position = UDim2.new(1, -15, 0, 92),
	Bg = CLR_BG_TERTIARY, Cr = 3, Parent = HUD,
})
UI.CheckpointBg.AnchorPoint = Vector2.new(1, 0)

UI.CheckpointFill = MakeFrame({
	Size = UDim2.new(0, 0, 1, 0),
	Bg = CLR_ACCENT_GREEN, Cr = 4, Parent = UI.CheckpointBg,
})

UI.FlagImage = Instance.new("ImageLabel")
UI.FlagImage.Name = "FlagImage"
UI.FlagImage.Size = UDim2.new(0, 70, 0, 70)
UI.FlagImage.Position = UDim2.new(1, -85, 0, 10)
UI.FlagImage.BackgroundTransparency = 1
UI.FlagImage.Image = ""
UI.FlagImage.Visible = false
UI.FlagImage.Parent = HUD

local PenaltyPopup = MakeLabel({
	Name = "PenaltyPopup",
	Size = UDim2.new(0, 360, 0, 44),
	Position = UDim2.new(0.5, -180, 0.62, 0),
	Text = "", TC = Colors.CUT_WARNING,
	Font = Enum.Font.GothamBlack, Bg = CLR_BG_PRIMARY,
	-- ScreenGui, not HUD: FALSE START fires BEFORE the HUD becomes visible
	-- at GO, so a HUD-parented popup was invisible exactly when it mattered.
	BgT = 0.3, Cr = 8, Parent = ScreenGui,
})

PenaltyPopup.Visible = false

local ToastLabel = MakeLabel({
	Name = "Toast",
	Size = UDim2.new(0, 380, 0, 32),
	Position = UDim2.new(0.5, -190, 1, -180),
	Text = "", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBold, Bg = CLR_BG_PRIMARY,
	BgT = 0.3, Cr = 6, Parent = ScreenGui,
})
ToastLabel.Visible = false
-- Shared UI-effect state lives in one table: this chunk is near Luau's
-- 200-local register limit, so new top-level state must not add locals.
local MXFX = { toastGen = 0, penaltyGen = 0, flagGen = 0, gateLocked = false, freeCamRunning = false }

-- Missed-checkpoint warning: sits directly UNDER the TRACK CUT popup and uses
-- the same show/fade timing, so it reads as part of the same warning and
-- players know to hit RETRY. Lives on MXFX because this chunk is at Luau's
-- 200-local ceiling -- new top-level locals will not compile.
MXFX.missPopup = MakeLabel({
	Name = "MissPopup",
	Size = UDim2.new(0, 360, 0, 30),
	Position = UDim2.new(0.5, -180, 0.62, 46),
	Text = "", TC = Colors.CUT_WARNING,
	Font = Enum.Font.GothamBold, Bg = CLR_BG_PRIMARY,
	BgT = 0.3, Cr = 8, Parent = ScreenGui,
})
MXFX.missPopup.TextSize = 20
MXFX.missPopup.Visible = false

function MXFX.showMissedCheckpoint()
	MXFX.missGen = (MXFX.missGen or 0) + 1
	local myGen = MXFX.missGen
	if MXFX.missTween then MXFX.missTween:Cancel() end
	MXFX.missPopup.Text = "MISSED CHECKPOINT - PRESS RETRY"
	MXFX.missPopup.TextTransparency = 0
	MXFX.missPopup.Visible = true
	task.delay(RaceConfig.UI.PENALTY_DISPLAY_TIME, function()
		if MXFX.missGen ~= myGen then return end
		MXFX.missTween = Tween(MXFX.missPopup, { TextTransparency = 1 }, RaceConfig.UI.NOTIFICATION_FADE)
		MXFX.missTween:Play()
		MXFX.missTween.Completed:Once(function()
			if MXFX.missGen ~= myGen then return end
			MXFX.missPopup.Visible = false
			MXFX.missPopup.TextTransparency = 0
		end)
	end)
end

UI.StandingsPanel = MakeFrame({
	Name = "StandingsPanel",
	Size = UDim2.new(0, 260, 0, 320),
	Position = UDim2.new(1, -10, 0.5, -160),
	Bg = CLR_BG_PRIMARY, BgT = 0.25,
	Vis = false, Cr = 8, Parent = ScreenGui,
})
UI.StandingsPanel.AnchorPoint = Vector2.new(1, 0.5)
UI.StandingsPanel.ClipsDescendants = true

UI.StandingsLapHeader = MakeLabel({
	Name = "LapHeader",
	Size = UDim2.new(1, 0, 0, 32),
	Position = UDim2.new(0, 0, 0, 0),
	Text = "LAP 0 / 0", TC = CLR_GOLD,
	Font = Enum.Font.GothamBlack,
	Bg = Color3.fromRGB(20, 20, 28), BgT = 0.2,
	Cr = 8, Parent = UI.StandingsPanel,
})

UI.StandingsScroll = MakeScroll({
	Name = "StandingsScroll",
	Size = UDim2.new(1, -6, 1, -38),
	Position = UDim2.new(0, 3, 0, 35),
	BgT = 1, Pad = 2, Parent = UI.StandingsPanel,
})

local LeaveRaceButton = MakeButton({
	Size = UDim2.new(0, 110, 0, 36),
	Position = UDim2.new(0, 130, 0, 10),
	Bg = Color3.fromRGB(120, 40, 40),
	Text = "LEAVE RACE", Cr = 10, Parent = ScreenGui,
	Font = Enum.Font.GothamBlack
})
LeaveRaceButton.ZIndex = 5
LeaveRaceButton.Visible = false

local RetryButton = MakeButton({
	Name = "RetryButton",
	Size = UDim2.new(0, 110, 0, 36),
	Position = UDim2.new(0, 250, 0, 10),
	Bg = Colors.CUT_WARNING, Text = "RETRY",
	Font = Enum.Font.GothamBlack, Cr = 8, Parent = HUD,
})
RetryButton.Visible = false

UI.DnfBanner = MakeFrame({
	Name = "DnfBanner",
	Size = UDim2.new(0, 600, 0, 110),
	Position = UDim2.new(0.5, 0, 0.4, 0),
	Bg = Color3.fromRGB(40, 12, 12),
	Vis = false, Cr = 16, Parent = ScreenGui,
})
UI.DnfBanner.AnchorPoint = Vector2.new(0.5, 0.5)
UI.DnfBanner.ZIndex = 100

do
	local sc = Instance.new("UISizeConstraint")
	sc.MinSize, sc.MaxSize = Vector2.new(320, 90), Vector2.new(900, 130)
	sc.Parent = UI.DnfBanner
end

do
	local DnfBannerStroke = Instance.new("UIStroke")
	DnfBannerStroke.Color = Colors.DNF_ALERT
	DnfBannerStroke.Thickness = 3
	DnfBannerStroke.Parent = UI.DnfBanner
end

UI.DnfBannerTitle = MakeLabel({
	Size = UDim2.new(1, -16, 0, 50),
	Position = UDim2.new(0, 8, 0, 6),
	Text = "DNF", TC = Colors.DNF_ALERT,
	Font = Enum.Font.GothamBlack, Parent = UI.DnfBanner,
})

UI.DnfBannerReason = MakeLabel({
	Size = UDim2.new(1, -16, 0, 42),
	Position = UDim2.new(0, 8, 0, 60),
	Text = "", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBold, Parent = UI.DnfBanner,
})

UI.PbToast = MakeFrame({
	Name = "PbToast",
	Size = UDim2.new(0, 360, 0, 56),
	Position = UDim2.new(0.5, -180, 0, 80),
	Bg = Color3.fromRGB(40, 30, 8),
	Vis = false, Cr = 10, Parent = ScreenGui,
})
UI.PbToast.ZIndex = 90

do
	local PbToastStroke = Instance.new("UIStroke")
	PbToastStroke.Color = CLR_GOLD
	PbToastStroke.Thickness = 2
	PbToastStroke.Parent = UI.PbToast
end

UI.PbToastTitle = MakeLabel({
	Size = UDim2.new(1, -8, 0, 26),
	Position = UDim2.new(0, 4, 0, 4),
	Text = "NEW PERSONAL BEST",
	TC = CLR_GOLD, Font = Enum.Font.GothamBlack, Parent = UI.PbToast,
})

UI.PbToastDetail = MakeLabel({
	Size = UDim2.new(1, -8, 0, 26),
	Position = UDim2.new(0, 4, 0, 30),
	Text = "", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBold, Parent = UI.PbToast,
})

UI.CountdownOverlay = MakeFrame({
	Name = "CountdownOverlay",
	Size = UDim2.new(1, 0, 1, 0),
	BgT = 1, Vis = false, Parent = ScreenGui,
})

UI.PitboardText = MakeLabel({
	Name = "PitboardText",
	Size = UDim2.new(0.3, 0, 0.15, 0),
	Position = UDim2.new(0.35, 0, 0.35, 0),
	Text = "", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBlack, Bg = CLR_BG_PRIMARY,
	BgT = 0.3, Cr = 12, Parent = UI.CountdownOverlay,
})
UI.PitboardText.Visible = false

UI.LightPanel = MakeFrame({
	Name = "LightPanel",
	Size = UDim2.new(0, 180, 0, 60),
	Position = UDim2.new(0.5, -90, 0.25, -35),
	Bg = Color3.fromRGB(15, 15, 15),
	Cr = 8, Vis = false, Parent = UI.CountdownOverlay,
})

UI.LightRed = MakeFrame({
	Size = UDim2.new(0, 44, 0, 44),
	Position = UDim2.new(0, 8, 0.5, -22),
	Bg = Colors.LIGHT_OFF, Cr = 22, Parent = UI.LightPanel,
})

UI.LightYellow = MakeFrame({
	Size = UDim2.new(0, 44, 0, 44),
	Position = UDim2.new(0.5, -22, 0.5, -22),
	Bg = Colors.LIGHT_OFF, Cr = 22, Parent = UI.LightPanel,
})

UI.LightGreen = MakeFrame({
	Size = UDim2.new(0, 44, 0, 44),
	Position = UDim2.new(1, -52, 0.5, -22),
	Bg = Colors.LIGHT_OFF, Cr = 22, Parent = UI.LightPanel,
})

local GatePanel = MakeFrame({
	Name = "GatePanel",
	Size = UDim2.new(0.6, 0, 0, 120),
	Position = UDim2.new(0.2, 0, 1, -135),
	Bg = CLR_BG_PRIMARY, BgT = 0.15,
	Vis = false, Cr = 10, Parent = ScreenGui,
})

local GateTitleLabel = MakeLabel({
	Name = "GateTitle",
	Size = UDim2.new(1, -100, 0, 24),
	Text = "SELECT YOUR GATE",
	TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBold, Parent = GatePanel,
})

local GateTimerLabel = MakeLabel({
	Size = UDim2.new(0, 80, 0, 24),
	Position = UDim2.new(1, -85, 0, 0),
	Text = "30s", TC = CLR_ACCENT_RED,
	Font = Enum.Font.GothamBold, Parent = GatePanel,
})

local GateScroll = Instance.new("ScrollingFrame")
GateScroll.Size = UDim2.new(1, -8, 1, -56)
GateScroll.Position = UDim2.new(0, 4, 0, 26)
GateScroll.BackgroundTransparency = 1
GateScroll.BorderSizePixel = 0
GateScroll.ScrollBarThickness = 3
GateScroll.ScrollingDirection = Enum.ScrollingDirection.X
GateScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
GateScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
GateScroll.Parent = GatePanel

do
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = GateScroll
end

local HostBeginButton = MakeButton({
	Name = "HostBeginButton",
	Size = UDim2.new(0, 260, 0, 56),
	Position = UDim2.new(0.5, -130, 1, -80),
	Bg = CLR_ACCENT_GREEN, Text = "BEGIN GATE SELECTION",
	Font = Enum.Font.GothamBlack, Cr = 10, Parent = ScreenGui,
})
HostBeginButton.Visible = false

local HostEndGateButton = MakeButton({
	Name = "HostEndGateButton",
	Size = UDim2.new(0, 220, 0, 40),
	Position = UDim2.new(0.5, -110, 0, 130),
	Bg = CLR_ACCENT_GREEN, Text = "END GATE SELECTION",
	Font = Enum.Font.GothamBlack, Cr = 8, Parent = ScreenGui,
})
HostEndGateButton.Visible = false


State.HostBeginCountdownButton = MakeButton({
	Name = "HostBeginCountdownButton",
	Size = UDim2.new(0, 260, 0, 56),
	Position = UDim2.new(0.5, -130, 1, -80),
	Bg = CLR_ACCENT_GREEN, Text = "BEGIN RACE COUNTDOWN",
	Font = Enum.Font.GothamBlack, Cr = 10, Parent = ScreenGui,
})
State.HostBeginCountdownButton.Visible = false

State.RaceInfoLabel = MakeLabel({
	Name = "RaceInfoLabel",
	Size = UDim2.new(0, 240, 0, 50),
	Position = UDim2.new(0.5, -120, 1, -190),
	Text = "",
	TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBold,
	Bg = Color3.fromRGB(15, 15, 20), BgT = 0.3, Cr = 6,
	Parent = ScreenGui,
})
State.RaceInfoLabel.Visible = false

State.LastRaceId = nil
State.LastRaceSpectateButton = MakeButton({
	Name = "LastRaceSpectateButton",
	Size = UDim2.new(0, 220, 0, 44),
	Position = UDim2.new(0.5, -110, 1, -80),
	Bg = CLR_ACCENT_BLUE, Text = "SPECTATE LAST RACE",
	Font = Enum.Font.GothamBlack, Cr = 8, Parent = ScreenGui,
})
State.LastRaceSpectateButton.Visible = false

local function IsLocalHost() return State.HostUserId == LocalPlayer.UserId end

HostBeginButton.MouseButton1Click:Connect(function()
	if not State.RaceId or not IsLocalHost() then return end
	HostCommand:FireServer({ RaceId = State.RaceId, Command = "BEGIN_RACE" })
	HostBeginButton.Visible = false
end)

HostEndGateButton.MouseButton1Click:Connect(function()
	if not State.RaceId or not IsLocalHost() then return end
	HostCommand:FireServer({ RaceId = State.RaceId, Command = "END_GATE_PICK" })
	HostEndGateButton.Visible = false
end)

State.HostBeginCountdownButton.MouseButton1Click:Connect(function()
	if not State.RaceId or not IsLocalHost() then return end
	HostCommand:FireServer({ RaceId = State.RaceId, Command = "BEGIN_COUNTDOWN" })
	State.HostBeginCountdownButton.Visible = false
end)

State.UpdateRaceInfoLabel = function()
	if not IsLocalHost() then
		State.RaceInfoLabel.Visible = false
		return
	end
	local count = State.RacerCount or 1
	local max = State.MaxRacers or 8
	local pw = State.Password
	local pwLine = (pw and pw ~= "") and ("Password: " .. pw) or "No Password"
	State.RaceInfoLabel.Text = string.format("%d/%d Racers\n%s", count, max, pwLine)
	State.RaceInfoLabel.Visible = true
end

UI.ResultsBoard = MakeFrame({
	Name = "ResultsBoard",
	Size = UDim2.new(0.55, 0, 0.7, 0),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Vis = false, Cr = 12, Parent = ScreenGui,
})
UI.ResultsBoard.AnchorPoint = Vector2.new(0.5, 0.5)

do
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.3
	aspect.AspectType = Enum.AspectType.ScaleWithParentSize
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = UI.ResultsBoard

	local sc = Instance.new("UISizeConstraint")
	sc.MinSize, sc.MaxSize = Vector2.new(300, 230), Vector2.new(800, 600)
	sc.Parent = UI.ResultsBoard
end

UI.ResultsTitle = MakeLabel({
	Size = UDim2.new(1, 0, 0, 40),
	Text = "RACE RESULTS",
	TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack, Parent = UI.ResultsBoard,
})

UI.FastestLapLabel = MakeLabel({
	Size = UDim2.new(1, 0, 0, 24),
	Position = UDim2.new(0, 0, 0, 40),
	Text = "", TC = CLR_GOLD,
	Font = Enum.Font.GothamBold, Parent = UI.ResultsBoard,
})

UI.ResultsScroll = MakeScroll({
	Size = UDim2.new(1, -8, 1, -72),
	Position = UDim2.new(0, 4, 0, 68),
	Bg = CLR_BG_SECONDARY, BgT = 0.5,
	Cr = 6, Pad = 3, Parent = UI.ResultsBoard,
})

UI.ResultsCloseButton = MakeButton({
	Size = UDim2.new(0, 36, 0, 36),
	Position = UDim2.new(1, -40, 0, 2),
	Bg = CLR_ACCENT_RED, Text = "X", Cr = 6, Parent = UI.ResultsBoard,
})

local SpectatorHUD = MakeFrame({
	Name = "SpectatorHUD",
	Size = UDim2.new(1, 0, 0, 50),
	Position = UDim2.new(0, 0, 1, -55),
	Bg = CLR_BG_PRIMARY, BgT = 0.3,
	Vis = false, Cr = 0, Parent = ScreenGui,
})

MakeLabel({
	Size = UDim2.new(0.1, 0, 1, 0),
	Position = UDim2.new(0.01, 0, 0, 0),
	Text = "SPECTATING", TC = CLR_TEXT_MUTED,
	Font = Enum.Font.GothamBold,
	XA = Enum.TextXAlignment.Left, Parent = SpectatorHUD,
})

local SpectatorName = MakeLabel({
	Size = UDim2.new(0.14, 0, 1, 0),
	Position = UDim2.new(0.11, 0, 0, 0),
	Text = "-", TC = CLR_TEXT_PRIMARY,
	Font = Enum.Font.GothamBold,
	XA = Enum.TextXAlignment.Left, Parent = SpectatorHUD,
})

local SpectatorStats = MakeLabel({
	Size = UDim2.new(0.15, 0, 1, 0),
	Position = UDim2.new(0.25, 0, 0, 0),
	Text = "", TC = CLR_TEXT_MUTED,
	Font = Enum.Font.Gotham,
	XA = Enum.TextXAlignment.Left, Parent = SpectatorHUD,
})

local PreviousButton = MakeButton({
	Size = UDim2.new(0, 40, 0, 36),
	Position = UDim2.new(0.42, 0, 0, 7),
	Bg = CLR_ACCENT_BLUE, Text = "<", Cr = 6, Parent = SpectatorHUD,
})

local NextButton = MakeButton({
	Size = UDim2.new(0, 40, 0, 36),
	Position = UDim2.new(0.42, 44, 0, 7),
	Bg = CLR_ACCENT_BLUE, Text = ">", Cr = 6, Parent = SpectatorHUD,
})

local SpectatorDropdownButton = MakeButton({
	Size = UDim2.new(0, 130, 0, 36),
	Position = UDim2.new(0.42, 90, 0, 7),
	Bg = CLR_BG_TERTIARY, Text = "Pick Racer", Cr = 6, Parent = SpectatorHUD,
})

local SpectatorDropdown = MakeScroll({
	Name = "SpectatorDropdown",
	Size = UDim2.new(0, 180, 0, 200),
	Position = UDim2.new(0.42, 90, 1, -255),
	Bg = CLR_BG_SECONDARY, BgT = 0.1,
	Cr = 6, Pad = 2, Vis = false, Parent = ScreenGui,
})

local FreeCamButton = MakeButton({
	Size = UDim2.new(0, 80, 0, 36),
	Position = UDim2.new(0.42, 224, 0, 7),
	Bg = CLR_BG_TERTIARY, Text = "Free Cam", Cr = 6, Parent = SpectatorHUD,
})

local LeaveToSpawnButton = MakeButton({
	Name = "LeaveToSpawnButton",
	Size = UDim2.new(0, 140, 0, 36),
	Position = UDim2.new(1, -150, 0, 7),
	Bg = CLR_ACCENT_RED, Text = "LEAVE TO SPAWN", Cr = 6, Parent = SpectatorHUD,
})

local PasswordPrompt = MakeFrame({
	Name = "PasswordPrompt",
	Size = UDim2.new(0, 300, 0, 150),
	Position = UDim2.new(0.5, -150, 0.5, -75),
	Vis = false, Cr = 10, Parent = ScreenGui,
})

MakeLabel({
	Size = UDim2.new(1, 0, 0, 30),
	Text = "Enter Password",
	TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBold, Parent = PasswordPrompt,
})

local PasswordInput = Instance.new("TextBox")
PasswordInput.Size = UDim2.new(0.8, 0, 0, 36)
PasswordInput.Position = UDim2.new(0.1, 0, 0, 40)
PasswordInput.BackgroundColor3 = CLR_BG_TERTIARY
PasswordInput.BorderSizePixel = 0
PasswordInput.Text = ""
PasswordInput.PlaceholderText = "Password..."
PasswordInput.TextColor3 = CLR_TEXT_PRIMARY
PasswordInput.PlaceholderColor3 = CLR_TEXT_MUTED
PasswordInput.TextScaled = true
PasswordInput.Font = Enum.Font.Gotham
PasswordInput.ClearTextOnFocus = true
PasswordInput.Parent = PasswordPrompt
ApplyCorner(PasswordInput, 6)

local PasswordOkButton = MakeButton({
	Size = UDim2.new(0.35, 0, 0, 32),
	Position = UDim2.new(0.1, 0, 0, 90),
	Bg = CLR_ACCENT_GREEN, Text = "Join", Cr = 6, Parent = PasswordPrompt,
})

local PasswordCancelButton = MakeButton({
	Size = UDim2.new(0.35, 0, 0, 32),
	Position = UDim2.new(0.55, 0, 0, 90),
	Bg = CLR_ACCENT_RED, Text = "Cancel", Cr = 6, Parent = PasswordPrompt,
})

local SwitchTab, RefreshRaceList, RefreshStats, RefreshLeaderboard, RefreshTrackRecords, BuildHostPanel

SwitchTab = function(tabName)
	State.Tab = tabName
	print("[MX-DEBUG] [RaceClient] Hub tab switched to:", tabName)
	for name, content in pairs(TabContents) do
		content.Visible = (name == tabName)
	end
	for name, button in pairs(TabButtons) do
		button.BackgroundColor3 = (name == tabName) and CLR_ACCENT_BLUE or CLR_BG_TERTIARY
	end

	if tabName == "RACES" then task.spawn(RefreshRaceList)
	elseif tabName == "STATS" then task.spawn(RefreshStats)
	elseif tabName == "LEADERBOARD" then task.spawn(RefreshLeaderboard)
	elseif tabName == "RECORDS" then task.spawn(RefreshTrackRecords)
	elseif tabName == "HOST" then task.spawn(BuildHostPanel) end
end

local function OnHubVisibleChanged()
	local open = HubPanel.Visible
	State.HubOpen = open
	if open then
		HubPanel.BackgroundTransparency = 1
		Tween(HubPanel, { BackgroundTransparency = 0 }, 0.25):Play()
		SwitchTab(State.Tab or "RACES")
	else
		Tween(HubPanel, { BackgroundTransparency = 1 }, 0.2):Play()
	end
end
HubPanel:GetPropertyChangedSignal("Visible"):Connect(OnHubVisibleChanged)

local function ToggleHub()
	HubPanel.Visible = not HubPanel.Visible
end

for tabName, button in pairs(TabButtons) do
	button.MouseButton1Click:Connect(function() SwitchTab(tabName) end)
end

local PendingPasswordRaceId = nil
local RaceListScroll = nil

local OpenBikePickerForRace
local CloseBikePicker
local PendingPasswordBikeClass = nil
local StopSpectating, ResetState, ShowToast

do
	local BikePickerFrame
	local BikePickerScroll
	local BikePickerCloseBtn
	local BikePickerTitle
	local BikePickerItemTemplate
	local BikePickerEmptyLabel = nil
	local BikePickerDynamicItems = {}
	local PendingPickerRaceId = nil
	local PendingPickerPassword = nil

	CloseBikePicker = function()
		for _, item in ipairs(BikePickerDynamicItems) do
			if item.Parent then item:Destroy() end
		end
		BikePickerDynamicItems = {}
		if BikePickerEmptyLabel and BikePickerEmptyLabel.Parent then
			BikePickerEmptyLabel:Destroy()
			BikePickerEmptyLabel = nil
		end
		if BikePickerFrame then BikePickerFrame.Visible = false end
		if HubPanel then
			HubPanel.Visible = State.HubOpen == true
			HubPanel.BackgroundTransparency = 0
		end
		State.PickerOpen = false
		if State._pendingWaitingForHost then
			State._pendingWaitingForHost = false
			UI.PhaseBanner.Visible = true
			UI.PhaseBannerLabel.Text = "WAITING FOR HOST"
			UI.PhaseBannerLabel.TextColor3 = Colors.CUT_WARNING
			HostBeginButton.Visible = IsLocalHost()
			if IsLocalHost() then LeaveRaceButton.Text = "CANCEL RACE" end
		end
		PendingPickerRaceId = nil
		PendingPickerPassword = nil
	end

	local function BuildBikeItem(displayClone, bikeName, bikeBrand, onClick)
		local item = BikePickerItemTemplate:Clone()
		item.Name = "item_" .. bikeName
		item.Visible = true
		item.Parent = BikePickerScroll
		local nameLbl  = item:FindFirstChild("motocyclename")
		local brandLbl = item:FindFirstChild("motocyclebrand")
		if nameLbl  then nameLbl.Text  = bikeName end
		if brandLbl then brandLbl.Text = bikeBrand or "" end
		item.MouseButton1Click:Connect(onClick)
		return item
	end

	local function ShowBikePickerEmptyState(classDisplayName)
		if BikePickerEmptyLabel and BikePickerEmptyLabel.Parent then BikePickerEmptyLabel:Destroy() end
		BikePickerEmptyLabel = Instance.new("TextLabel")
		BikePickerEmptyLabel.Size = UDim2.new(1, -20, 0.3, 0)
		BikePickerEmptyLabel.Position = UDim2.new(0, 10, 0.35, 0)
		BikePickerEmptyLabel.BackgroundTransparency = 1
		BikePickerEmptyLabel.Text = ("No bikes available for %s class"):format(classDisplayName)
		BikePickerEmptyLabel.TextColor3 = CLR_TEXT_MUTED
		BikePickerEmptyLabel.TextScaled = true
		BikePickerEmptyLabel.Font = Enum.Font.GothamBold
		BikePickerEmptyLabel.Parent = BikePickerScroll
	end

	local function InitBikePickerRefs()
		if BikePickerFrame then return true end
		local pg = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
		local mxScreen = pg and pg:WaitForChild("mx", 5)
		if not mxScreen then warn("[R4] mx ScreenGui missing"); return false end
		local main = mxScreen:WaitForChild("main", 5)
		local spawner = main and main:WaitForChild("spawner", 5)
		if not spawner then warn("[R4] mx.main.spawner missing"); return false end
		BikePickerFrame    = spawner
		BikePickerScroll   = spawner:WaitForChild("ScrollingFrame", 5)
		BikePickerCloseBtn = spawner:WaitForChild("X", 5)
		BikePickerTitle    = spawner:WaitForChild("title", 5)
		if not (BikePickerScroll and BikePickerCloseBtn and BikePickerTitle) then
			BikePickerFrame = nil
			warn("[R4] mx.main.spawner children missing")
			return false
		end

		for _, child in ipairs(BikePickerScroll:GetChildren()) do
			if child:IsA("ImageButton") and child.Name == "item" then
				if not BikePickerItemTemplate then BikePickerItemTemplate = child end
				child.Visible = false
			end
		end

		BikePickerCloseBtn.MouseButton1Click:Connect(CloseBikePicker)
		return true
	end

	OpenBikePickerForRace = function(raceId, bikeClassId, password)
		if not InitBikePickerRefs() then
			ShowToast("Bike picker unavailable - try again", CLR_ACCENT_RED, 3)
			return
		end
		if not BikePickerItemTemplate then
			ShowToast("Bike picker template missing - check mx.main.spawner", CLR_ACCENT_RED, 3)
			return
		end
		State.PickerOpen = true

		local classDef
		for _, c in ipairs(RaceConfig.BIKE_CLASSES) do
			if c.Id == bikeClassId then classDef = c; break end
		end
		if not classDef then
			classDef = { Id = "open", DisplayName = "Open", Allowed = nil }
		end

		PendingPickerRaceId = raceId
		PendingPickerPassword = password

		local capturedRaceId = raceId
		local capturedPassword = password

		BikePickerTitle.Visible = false
		BikePickerFrame.Visible = true
		if HubPanel then HubPanel.Visible = false end

		for _, item in ipairs(BikePickerDynamicItems) do
			if item.Parent then item:Destroy() end
		end
		BikePickerDynamicItems = {}
		if BikePickerEmptyLabel and BikePickerEmptyLabel.Parent then
			BikePickerEmptyLabel:Destroy()
			BikePickerEmptyLabel = nil
		end

		local svm = ReplicatedStorage:FindFirstChild("SpawnerViewportModels")
		if not svm then
			ShowBikePickerEmptyState(classDef.DisplayName)
			warn("[R4] SpawnerViewportModels missing - free-roam spawner not initialized")
			return
		end

		local function isAllowed(bikeClass)
			if not classDef.Allowed then return true end
			for _, a in ipairs(classDef.Allowed) do
				if a == bikeClass then return true end
			end
			return false
		end

		-- Reset scroll per class switch: keeping the previous class's scroll
		-- position left the list looking stuck/empty.
		if BikePickerScroll then BikePickerScroll.CanvasPosition = Vector2.new(0, 0) end

		local count = 0
		for _, displayClone in ipairs(svm:GetChildren()) do
			local bikeClass = displayClone:GetAttribute("BikeClass")
			local blocked   = displayClone:GetAttribute("Blocked")
			if blocked ~= true and isAllowed(bikeClass) then
				local brand = displayClone:GetAttribute("CarCategory") or ""
				local bikeName = displayClone.Name
				local onClick = function()
					local payload = { RaceId = capturedRaceId, BikeName = bikeName }
					if capturedPassword then payload.Password = capturedPassword end
					JoinRaceEvent:FireServer(payload)
					CloseBikePicker()
					if IsLocalHost() then
						HubPanel.Visible = false
						State.HubOpen = false
					end
				end
				local item = BuildBikeItem(displayClone, bikeName, brand, onClick)
				table.insert(BikePickerDynamicItems, item)
				count = count + 1
			end
		end

		if count == 0 then
			ShowBikePickerEmptyState(classDef.DisplayName)
		end
	end
end

local function MakeRaceEntry(raceInfo, parent)
	local entry = MakeFrame({
		Name = "Race_" .. raceInfo.RaceId,
		Size = UDim2.new(1, -6, 0, 70),
		Bg = CLR_BG_TERTIARY, Cr = 6, Parent = parent,
	})

	local trackData = TrackConfig.GetTrack(raceInfo.TrackId)
	local thumbAsset = trackData and trackData.Thumbnail
	local hasThumb = thumbAsset and thumbAsset ~= "rbxassetid://0" and thumbAsset ~= ""

	if hasThumb then
		local thumb = Instance.new("ImageLabel")
		thumb.Size = UDim2.new(0, 135, 0, 58)
		thumb.Position = UDim2.new(0, 4, 0.5, -29)
		thumb.BackgroundTransparency = 1
		thumb.Image = thumbAsset
		thumb.Parent = entry
		ApplyCorner(thumb, 4)
	end

	local textOffset = hasThumb and 0.15 or 0.02

	MakeLabel({
		Size = UDim2.new(0.48, 0, 0.45, 0),
		Position = UDim2.new(textOffset, 0, 0.03, 0),
		Text = raceInfo.TrackName or "Unknown Track",
		TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBold,
		XA = Enum.TextXAlignment.Left, Parent = entry,
	})

	local lockIcon = raceInfo.HasPassword and "[LOCKED] " or ""
	local classLabel = raceInfo.BikeClass and (" | " .. raceInfo.BikeClass:upper()) or ""
	local detailText = lockIcon .. (raceInfo.Host or "SERVER")
		.. " | " .. (raceInfo.Status or "?")
		.. " | " .. (raceInfo.RacerCount or 0) .. "/" .. (raceInfo.MaxRacers or 0)
		.. " | " .. (raceInfo.Laps or 0) .. " laps"
		.. classLabel

	MakeLabel({
		Size = UDim2.new(0.6, 0, 0.4, 0),
		Position = UDim2.new(textOffset, 0, 0.5, 0),
		Text = detailText, TC = CLR_TEXT_MUTED,
		Font = Enum.Font.Gotham,
		XA = Enum.TextXAlignment.Left, Parent = entry,
	})

	local canJoin = raceInfo.Phase == RaceConfig.PHASE.INTERMISSION
		or raceInfo.Phase == RaceConfig.PHASE.GATE_PICK

	local joinButton = MakeButton({
		Size = UDim2.new(0.18, 0, 0.6, 0),
		Position = UDim2.new(0.8, 0, 0.2, 0),
		Bg = canJoin and CLR_ACCENT_GREEN or CLR_ACCENT_BLUE,
		Text = canJoin and "JOIN" or "SPECTATE",
		Cr = 6, Parent = entry,
	})

	joinButton.MouseButton1Click:Connect(function()
		print("[MX-DEBUG] [RaceClient] Join clicked on race:", raceInfo.RaceId, "| canJoin:", canJoin)
		if raceInfo.HasPassword and canJoin then
			PendingPasswordRaceId = raceInfo.RaceId
			PendingPasswordBikeClass = raceInfo.BikeClass or "open"
			PasswordInput.Text = ""
			PasswordPrompt.Visible = true
			return
		end
		if not canJoin then
			if State.IsSpec then StopSpectating(); return end
			local now = tick()
			if now - (State.LastSpectateClickTick or 0) < 1 then return end
			State.LastSpectateClickTick = now
			JoinRaceEvent:FireServer({ RaceId = raceInfo.RaceId, Action = "SPECTATE" })
			HubPanel.Visible = false
			State.HubOpen = false
		else
			OpenBikePickerForRace(raceInfo.RaceId, raceInfo.BikeClass or "open", nil)
		end
	end)
end

local function EnsureRaceListScroll()
	local content = TabContents["RACES"]
	if RaceListScroll and RaceListScroll.Parent == content then return RaceListScroll end
	ClearChildren(content, {})
	RaceListScroll = MakeScroll({
		Size = UDim2.new(1, 0, 1, 0),
		BgT = 1, Pad = 5, Parent = content,
	})
	return RaceListScroll
end

local function RenderRaceList(list)
	local scroll = EnsureRaceListScroll()
	ClearChildren(scroll, { UIListLayout = true, UIPadding = true })

	if not list or #list == 0 then
		MakeLabel({
			Size = UDim2.new(1, 0, 0, 40),
			Text = "No active races", TC = CLR_TEXT_MUTED,
			Font = Enum.Font.Gotham, Parent = scroll,
		})
		return
	end

	-- Races with players float to the top (most populated first), empty
	-- server lobbies sink; ties settle alphabetically so the list is stable.
	table.sort(list, function(a, b)
		local ac, bc = a.RacerCount or 0, b.RacerCount or 0
		local aj, bj = ac > 0, bc > 0
		if aj ~= bj then return aj end
		if ac ~= bc then return ac > bc end
		return tostring(a.TrackName) < tostring(b.TrackName)
	end)

	for _, raceInfo in ipairs(list) do
		MakeRaceEntry(raceInfo, scroll)
	end
end

RefreshRaceList = function()
	RaceListScroll = nil
	local ok, list = pcall(function() return RequestRaceList:InvokeServer() end)
	if ok and list then
		print("[MX-DEBUG] [RaceClient] Refreshing race list:", #list, "races")
	end
	RenderRaceList(ok and list or nil)
end

PasswordOkButton.MouseButton1Click:Connect(function()
	if PendingPasswordRaceId then
		print("[MX-DEBUG] [RaceClient] Password OK clicked for race:", PendingPasswordRaceId)
		local raceId   = PendingPasswordRaceId
		local password = PasswordInput.Text
		local bikeCls  = PendingPasswordBikeClass or "open"
		PasswordPrompt.Visible = false
		PendingPasswordRaceId = nil
		PendingPasswordBikeClass = nil
		OpenBikePickerForRace(raceId, bikeCls, password)
	end
end)

PasswordCancelButton.MouseButton1Click:Connect(function()
	PasswordPrompt.Visible = false
	PendingPasswordRaceId = nil
end)

RaceListUpdate.OnClientEvent:Connect(function(list)
	if State.HubOpen and State.Tab == "RACES" then RenderRaceList(list) end
end)

RefreshStats = function()
	local content = TabContents["STATS"]
	ClearChildren(content, {})

	MakeLabel({
		Size = UDim2.new(1, 0, 0, 30), Text = "Loading...",
		TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = content,
	})

	local ok, stats = pcall(function() return RequestStats:InvokeServer() end)
	ClearChildren(content, {})

	if not ok or not stats then
		print("[MX-DEBUG] [RaceClient] Failed to load stats, ok=", ok)
		MakeLabel({
			Size = UDim2.new(1, 0, 0, 30), Text = "Failed to load stats",
			TC = CLR_ACCENT_RED, Font = Enum.Font.Gotham, Parent = content,
		})
		return
	end

	print("[MX-DEBUG] [RaceClient] Stats loaded |",
		"races:", stats.TotalRacesEntered or 0,
		"| 1st:", stats.FirstPlaceFinishes or 0)

	MakeLabel({
		Size = UDim2.new(1, 0, 0, 30), Text = "YOUR STATS",
		TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack, Parent = content,
	})

	local scroll = MakeScroll({
		Size = UDim2.new(1, 0, 1, -34),
		Position = UDim2.new(0, 0, 0, 34),
		BgT = 1, Pad = 3, Parent = content,
	})

	local statLines = {
		{ "1st Place",   stats.FirstPlaceFinishes  or 0 },
		{ "2nd Place",   stats.SecondPlaceFinishes or 0 },
		{ "3rd Place",   stats.ThirdPlaceFinishes  or 0 },
		{ "Races Entered",  stats.TotalRacesEntered   or 0 },
		{ "Races Finished", stats.TotalRacesFinished  or 0 },
		{ "DNFs",           stats.TotalDNFs           or 0 },
		{ "Track Cuts",     stats.TotalCuts           or 0 },
		{ "Laps Completed", stats.TotalLapsCompleted  or 0 },
	}

	for i, line in ipairs(statLines) do
		local row = MakeFrame({
			Size = UDim2.new(1, -4, 0, 30),
			Bg = i % 2 == 0 and CLR_BG_SECONDARY or CLR_BG_TERTIARY,
			Cr = 4, Parent = scroll,
		})
		row.LayoutOrder = i

		MakeLabel({
			Size = UDim2.new(0.6, 0, 1, 0),
			Position = UDim2.new(0.03, 0, 0, 0),
			Text = line[1], TC = CLR_TEXT_SECOND,
			Font = Enum.Font.Gotham,
			XA = Enum.TextXAlignment.Left, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.3, 0, 1, 0),
			Position = UDim2.new(0.65, 0, 0, 0),
			Text = tostring(line[2]), TC = CLR_TEXT_PRIMARY,
			Font = Enum.Font.GothamBold,
			XA = Enum.TextXAlignment.Right, Parent = row,
		})
	end

	local layoutIndex = #statLines + 1

	local function AddLapSection(title, data, color)
		if not data or not next(data) then return end

		local header = MakeLabel({
			Size = UDim2.new(1, -4, 0, 26),
			Text = "- " .. title .. " -",
			TC = color, Font = Enum.Font.GothamBold, Parent = scroll,
		})
		header.LayoutOrder = layoutIndex
		layoutIndex += 1

		for trackId, time in pairs(data) do
			local td = TrackConfig.GetTrack(trackId)
			local trackName = td and td.DisplayName or trackId

			local row = MakeFrame({
				Size = UDim2.new(1, -4, 0, 26),
				Bg = CLR_BG_TERTIARY, Cr = 4, Parent = scroll,
			})
			row.LayoutOrder = layoutIndex
			layoutIndex += 1

			MakeLabel({
				Size = UDim2.new(0.6, 0, 1, 0),
				Position = UDim2.new(0.03, 0, 0, 0),
				Text = trackName, TC = CLR_TEXT_SECOND,
				Font = Enum.Font.Gotham,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})

			MakeLabel({
				Size = UDim2.new(0.3, 0, 1, 0),
				Position = UDim2.new(0.65, 0, 0, 0),
				Text = RaceUtil.FormatTime(time), TC = color,
				Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Right, Parent = row,
			})
		end
	end

	AddLapSection("Best Lap Times", stats.BestLapTimes, CLR_IMPROVING)
	AddLapSection("Average Lap Times", stats.AverageLapTimes, CLR_TEXT_MUTED)
end

local LeaderboardCache = {}
local LeaderboardCacheTime = {}
local CurrentLeaderboardKey = "MostFirstPlace"

local LeaderboardCategories = {
	{ Key = "MostFirstPlace",     Label = "Most 1st"   },
	{ Key = "MostSecondPlace",    Label = "Most 2nd"   },
	{ Key = "MostThirdPlace",     Label = "Most 3rd"   },
	{ Key = "MostRacesCompleted", Label = "Most Races" },
}

for _, track in ipairs(TrackConfig.GetEnabledTracks()) do
	table.insert(LeaderboardCategories, {
		Key = "BestLap_" .. track.Id,
		Label = "Best: " .. track.DisplayName,
		IsLap = true,
	})
end

RefreshLeaderboard = function()
	local content = TabContents["LEADERBOARD"]
	ClearChildren(content, {})

	MakeLabel({
		Size = UDim2.new(1, 0, 0, 28),
		Text = "GLOBAL LEADERBOARD",
		TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack, Parent = content,
	})

	local categoryScroll = Instance.new("ScrollingFrame")
	categoryScroll.Size = UDim2.new(1, 0, 0, 32)
	categoryScroll.Position = UDim2.new(0, 0, 0, 30)
	categoryScroll.BackgroundTransparency = 1
	categoryScroll.BorderSizePixel = 0
	categoryScroll.ScrollBarThickness = 2
	categoryScroll.ScrollingDirection = Enum.ScrollingDirection.X
	categoryScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	categoryScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	categoryScroll.Parent = content

	do
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = categoryScroll
	end

	local categoryButtons = {}

	local dataScroll = MakeScroll({
		Size = UDim2.new(1, 0, 1, -68),
		Position = UDim2.new(0, 0, 0, 66),
		BgT = 1, Pad = 3, Parent = content,
	})

	local function LoadLeaderboardData(key, isLap)
		ClearChildren(dataScroll, { UIListLayout = true, UIPadding = true })
		local now = tick()

		if not (LeaderboardCache[key] and LeaderboardCacheTime[key]
			and now - LeaderboardCacheTime[key] < RaceConfig.UI.GLOBAL_LB_CACHE_DURATION) then

			MakeLabel({
				Size = UDim2.new(1, 0, 0, 28), Text = "Loading...",
				TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = dataScroll,
			})

			print("[MX-DEBUG] [RaceClient] Fetching leaderboard category:", key)

			local ok, data = pcall(function()
				return RequestGlobalLB:InvokeServer({ Category = key })
			end)

			print("[MX-DEBUG] [RaceClient] Leaderboard fetch for", key,
				"| ok:", ok, "| entries:", data and #data or 0)

			ClearChildren(dataScroll, { UIListLayout = true, UIPadding = true })
			if ok and data ~= nil then
				LeaderboardCache[key] = data
				LeaderboardCacheTime[key] = now
			else
				-- Denied/dropped fetch: don't cache emptiness for the full window.
				LeaderboardCache[key] = LeaderboardCache[key] or {}
				LeaderboardCacheTime[key] = nil
			end
		end

		local data = LeaderboardCache[key] or {}

		if #data == 0 then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 28), Text = "No data yet",
				TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = dataScroll,
			})
			return
		end

		for i, entry in ipairs(data) do
			local row = MakeFrame({
				Size = UDim2.new(1, -4, 0, 28),
				Bg = i % 2 == 0 and CLR_BG_SECONDARY or CLR_BG_TERTIARY,
				Cr = 4, Parent = dataScroll,
			})
			row.LayoutOrder = i

			local isLocalPlayer = entry.Name == LocalPlayer.Name
			local rankColor = i <= 3 and CLR_GOLD or CLR_TEXT_MUTED

			MakeLabel({
				Size = UDim2.new(0.1, 0, 1, 0),
				Text = "#" .. i, TC = rankColor,
				Font = Enum.Font.GothamBold, Parent = row,
			})

			MakeLabel({
				Size = UDim2.new(0.55, 0, 1, 0),
				Position = UDim2.new(0.12, 0, 0, 0),
				Text = entry.Name or "?",
				TC = isLocalPlayer and CLR_ACCENT_BLUE or CLR_TEXT_PRIMARY,
				Font = isLocalPlayer and Enum.Font.GothamBold or Enum.Font.Gotham,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})

			local valueText
			if isLap and type(entry.Value) == "number" then
				valueText = RaceUtil.FormatTime(entry.Value)
			else
				valueText = tostring(entry.Value or 0)
			end

			MakeLabel({
				Size = UDim2.new(0.2, 0, 1, 0),
				Position = UDim2.new(0.75, 0, 0, 0),
				Text = valueText, TC = CLR_TEXT_PRIMARY,
				Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Right, Parent = row,
			})
		end

		for k, btn in pairs(categoryButtons) do
			btn.BackgroundColor3 = k == key and CLR_ACCENT_BLUE or CLR_BG_TERTIARY
		end
	end

	for idx, category in ipairs(LeaderboardCategories) do
		local labelWidth = math.max(#category.Label * 8 + 10, 70)
		local btn = MakeButton({
			Name = "Cat_" .. category.Key,
			Size = UDim2.new(0, labelWidth, 1, -4),
			Bg = category.Key == CurrentLeaderboardKey and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
			Text = category.Label, Font = Enum.Font.Gotham,
			Cr = 4, Parent = categoryScroll,
		})
		btn.LayoutOrder = idx
		categoryButtons[category.Key] = btn

		btn.MouseButton1Click:Connect(function()
			CurrentLeaderboardKey = category.Key
			LoadLeaderboardData(category.Key, category.IsLap)
		end)
	end

	local currentCat
	for _, c in ipairs(LeaderboardCategories) do
		if c.Key == CurrentLeaderboardKey then currentCat = c; break end
	end
	LoadLeaderboardData(CurrentLeaderboardKey, currentCat and currentCat.IsLap or false)
end

local CurrentRecordsTrackId = nil

RefreshTrackRecords = function()
	local content = TabContents["RECORDS"]
	ClearChildren(content, {})

	MakeLabel({
		Size = UDim2.new(1, 0, 0, 28),
		Text = "TRACK RECORDS - TOP 10 BEST LAPS",
		TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack, Parent = content,
	})

	local trackPickerScroll = Instance.new("ScrollingFrame")
	trackPickerScroll.Size = UDim2.new(1, 0, 0, 32)
	trackPickerScroll.Position = UDim2.new(0, 0, 0, 30)
	trackPickerScroll.BackgroundTransparency = 1
	trackPickerScroll.BorderSizePixel = 0
	trackPickerScroll.ScrollBarThickness = 2
	trackPickerScroll.ScrollingDirection = Enum.ScrollingDirection.X
	trackPickerScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	trackPickerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	trackPickerScroll.Parent = content

	do
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = trackPickerScroll
	end

	local recordsScroll = MakeScroll({
		Size = UDim2.new(1, 0, 1, -68),
		Position = UDim2.new(0, 0, 0, 66),
		BgT = 1, Pad = 3, Parent = content,
	})

	local trackButtons = {}

	local function LoadTrackRecords(trackId)
		ClearChildren(recordsScroll, { UIListLayout = true, UIPadding = true })
		CurrentRecordsTrackId = trackId

		MakeLabel({
			Size = UDim2.new(1, 0, 0, 28), Text = "Loading records...",
			TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = recordsScroll,
		})

		print("[MX-DEBUG] [RaceClient] Fetching track records for:", trackId)

		local ok, records = pcall(function()
			return RequestTrackRecords:InvokeServer({ TrackId = trackId, Count = 10 })
		end)

		print("[MX-DEBUG] [RaceClient] Track records response | ok:", ok,
			"| count:", records and #records or 0)

		ClearChildren(recordsScroll, { UIListLayout = true, UIPadding = true })

		for k, btn in pairs(trackButtons) do
			btn.BackgroundColor3 = k == trackId and CLR_ACCENT_BLUE or CLR_BG_TERTIARY
		end

		if not ok or not records or #records == 0 then
			MakeLabel({
				Size = UDim2.new(1, 0, 0, 28),
				Text = "No records yet for this track",
				TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = recordsScroll,
			})
			return
		end

		for i, entry in ipairs(records) do
			local hasBike = entry.Bike ~= nil and entry.Bike ~= ""
			local row = MakeFrame({
				Size = UDim2.new(1, -4, 0, hasBike and 42 or 30),
				Bg = i % 2 == 0 and CLR_BG_SECONDARY or CLR_BG_TERTIARY,
				Cr = 4, Parent = recordsScroll,
			})
			row.LayoutOrder = i

			local isLocalPlayer = entry.Name == LocalPlayer.Name
			local rankColor = i == 1 and CLR_GOLD
				or i == 2 and CLR_SILVER
				or i == 3 and CLR_BRONZE
				or CLR_TEXT_MUTED

			MakeLabel({
				Size = UDim2.new(0.12, 0, 1, 0),
				Text = "#" .. i, TC = rankColor,
				Font = Enum.Font.GothamBlack, Parent = row,
			})

			MakeLabel({
				Size = UDim2.new(0.55, 0, 0, hasBike and 22 or 30),
				Position = UDim2.new(0.14, 0, 0, 0),
				Text = entry.Name or "?",
				TC = isLocalPlayer and CLR_ACCENT_BLUE or CLR_TEXT_PRIMARY,
				Font = isLocalPlayer and Enum.Font.GothamBold or Enum.Font.Gotham,
				XA = Enum.TextXAlignment.Left, Parent = row,
			})

			if hasBike then
				MakeLabel({
					Size = UDim2.new(0.55, 0, 0, 14),
					Position = UDim2.new(0.14, 0, 0, 24),
					Text = tostring(entry.Bike),
					TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham,
					XA = Enum.TextXAlignment.Left, Parent = row,
				})
			end

			MakeLabel({
				Size = UDim2.new(0.28, 0, 1, 0),
				Position = UDim2.new(0.7, 0, 0, 0),
				Text = (type(entry.Value) == "number") and RaceUtil.FormatTime(entry.Value) or "?",
				TC = i == 1 and CLR_GOLD or CLR_TEXT_PRIMARY,
				Font = Enum.Font.GothamBold,
				XA = Enum.TextXAlignment.Right, Parent = row,
			})
		end
	end

	local enabledTracks = TrackConfig.GetEnabledTracks()
	if #enabledTracks == 0 then
		MakeLabel({
			Size = UDim2.new(1, 0, 0, 30), Text = "No tracks available",
			TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = recordsScroll,
		})
		return
	end

	local defaultId = enabledTracks[1].Id
	if CurrentRecordsTrackId then
		local stillExists = false
		for _, t in ipairs(enabledTracks) do
			if t.Id == CurrentRecordsTrackId then stillExists = true; break end
		end
		if not stillExists then CurrentRecordsTrackId = defaultId end
	else
		CurrentRecordsTrackId = defaultId
	end

	for idx, track in ipairs(enabledTracks) do
		local labelWidth = math.max(#track.DisplayName * 8 + 16, 90)
		local btn = MakeButton({
			Name = "TR_" .. track.Id,
			Size = UDim2.new(0, labelWidth, 1, -4),
			Bg = track.Id == CurrentRecordsTrackId and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
			Text = track.DisplayName, Font = Enum.Font.Gotham,
			Cr = 4, Parent = trackPickerScroll,
		})
		btn.LayoutOrder = idx
		trackButtons[track.Id] = btn

		btn.MouseButton1Click:Connect(function()
			LoadTrackRecords(track.Id)
		end)
	end

	LoadTrackRecords(CurrentRecordsTrackId)
end

BuildHostPanel = function()
	local content = TabContents["HOST"]
	ClearChildren(content, {})

	-- Positive result is cached in State.HasHost: the server rate-limits
	-- HasGamepass at 0.5/s, so re-invoking on every tab click can misreport
	-- a real owner as unowned.
	local hasGamepass = State.HasHost == true
	if not hasGamepass then
		pcall(function() hasGamepass = HasGamepassFunc:InvokeServer() end)
	end
	State.HasHost = hasGamepass
	print("[MX-DEBUG] [RaceClient] Host panel | hasGamepass:", hasGamepass)

	if not hasGamepass then
		MakeLabel({
			Size = UDim2.new(0.8, 0, 0.2, 0),
			Position = UDim2.new(0.1, 0, 0.15, 0),
			Text = "Host Gamepass Required",
			TC = CLR_GOLD, Font = Enum.Font.GothamBold, Parent = content,
		})

		MakeButton({
			Size = UDim2.new(0.4, 0, 0, 44),
			Position = UDim2.new(0.3, 0, 0.45, 0),
			Bg = CLR_ACCENT_GREEN, Text = "PURCHASE",
			Cr = 8, Parent = content,
		}).MouseButton1Click:Connect(function()
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(LocalPlayer, RaceConfig.HOST_GAMEPASS_ID)
			end)
		end)
		return
	end

	MakeLabel({
		Size = UDim2.new(1, 0, 0, 30), Text = "HOST A RACE",
		TC = CLR_TEXT_PRIMARY, Font = Enum.Font.GothamBlack, Parent = content,
	})

	local tracks = TrackConfig.GetEnabledTracks()
	local selectedTrack = tracks[1]
	local selectedLaps = selectedTrack and selectedTrack.DefaultLaps or 5
	local selectedMax = selectedTrack and selectedTrack.MaxRacers or 20

	MakeLabel({
		Size = UDim2.new(0.25, 0, 0, 26),
		Position = UDim2.new(0.02, 0, 0, 36),
		Text = "Track:", TC = CLR_TEXT_SECOND,
		Font = Enum.Font.Gotham,
		XA = Enum.TextXAlignment.Left, Parent = content,
	})

	local trackScroll = MakeScroll({
		Size = UDim2.new(0.55, 0, 0, math.min(#tracks * 36, 120)),
		Position = UDim2.new(0.3, 0, 0, 34),
		Bg = CLR_BG_SECONDARY, Pad = 3, Parent = content,
	})

	local trackButtons = {}

	local lapsLabel = MakeLabel({
		Size = UDim2.new(0.25, 0, 0, 26),
		Position = UDim2.new(0.02, 0, 0, 165),
		Text = "Laps: " .. selectedLaps,
		TC = CLR_TEXT_SECOND, Font = Enum.Font.Gotham,
		XA = Enum.TextXAlignment.Left, Parent = content,
	})

	local racersLabel = MakeLabel({
		Size = UDim2.new(0.25, 0, 0, 26),
		Position = UDim2.new(0.02, 0, 0, 200),
		Text = "Racers: " .. selectedMax,
		TC = CLR_TEXT_SECOND, Font = Enum.Font.Gotham,
		XA = Enum.TextXAlignment.Left, Parent = content,
	})

	for idx, track in ipairs(tracks) do
		local btn = MakeButton({
			Name = "Track_" .. track.Id,
			Size = UDim2.new(1, -6, 0, 30),
			Bg = idx == 1 and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
			Text = track.DisplayName .. " (Max " .. track.MaxRacers .. ")",
			Font = Enum.Font.Gotham, Cr = 4, Parent = trackScroll,
		})
		btn.LayoutOrder = idx
		trackButtons[track.Id] = btn

		btn.MouseButton1Click:Connect(function()
			selectedTrack = track
			selectedLaps = track.DefaultLaps
			selectedMax = track.MaxRacers
			lapsLabel.Text = "Laps: " .. selectedLaps
			racersLabel.Text = "Racers: " .. selectedMax
			for _, b in pairs(trackButtons) do b.BackgroundColor3 = CLR_BG_TERTIARY end
			btn.BackgroundColor3 = CLR_ACCENT_BLUE
		end)
	end

	MakeButton({
		Size = UDim2.new(0, 36, 0, 28),
		Position = UDim2.new(0.3, 0, 0, 165),
		Bg = CLR_ACCENT_RED, Text = "-", Cr = 4, Parent = content,
	}).MouseButton1Click:Connect(function()
		if selectedTrack then
			selectedLaps = math.max(RaceConfig.LIMITS.MIN_LAPS, selectedLaps - 1)
			lapsLabel.Text = "Laps: " .. selectedLaps
		end
	end)

	MakeButton({
		Size = UDim2.new(0, 36, 0, 28),
		Position = UDim2.new(0.3, 42, 0, 165),
		Bg = CLR_ACCENT_GREEN, Text = "+", Cr = 4, Parent = content,
	}).MouseButton1Click:Connect(function()
		if selectedTrack then
			local maxLaps = math.min(RaceConfig.LIMITS.MAX_LAPS, selectedTrack.MaxLaps)
			selectedLaps = math.min(maxLaps, selectedLaps + 1)
			lapsLabel.Text = "Laps: " .. selectedLaps
		end
	end)

	MakeButton({
		Size = UDim2.new(0, 36, 0, 28),
		Position = UDim2.new(0.3, 0, 0, 200),
		Bg = CLR_ACCENT_RED, Text = "-", Cr = 4, Parent = content,
	}).MouseButton1Click:Connect(function()
		if selectedTrack then
			selectedMax = math.max(RaceConfig.LIMITS.MIN_RACERS, selectedMax - 1)
			racersLabel.Text = "Racers: " .. selectedMax
		end
	end)

	MakeButton({
		Size = UDim2.new(0, 36, 0, 28),
		Position = UDim2.new(0.3, 42, 0, 200),
		Bg = CLR_ACCENT_GREEN, Text = "+", Cr = 4, Parent = content,
	}).MouseButton1Click:Connect(function()
		if selectedTrack then
			selectedMax = math.min(selectedTrack.MaxRacers, selectedMax + 1)
			racersLabel.Text = "Racers: " .. selectedMax
		end
	end)

	local passwordEnabled = false
	local passwordText = ""

	MakeLabel({
		Size = UDim2.new(0.25, 0, 0, 26),
		Position = UDim2.new(0.02, 0, 0, 240),
		Text = "Class:", TC = CLR_TEXT_SECOND,
		Font = Enum.Font.Gotham,
		XA = Enum.TextXAlignment.Left, Parent = content,
	})

	local selectedClass = RaceConfig.DEFAULT_BIKE_CLASS or "open"
	local classButtons = {}

	local classScroll = Instance.new("ScrollingFrame")
	classScroll.Size = UDim2.new(0.65, 0, 0, 28)
	classScroll.Position = UDim2.new(0.02, 0, 0, 240)
	classScroll.BackgroundTransparency = 1
	classScroll.BorderSizePixel = 0
	classScroll.ScrollBarThickness = 2
	classScroll.ScrollingDirection = Enum.ScrollingDirection.X
	classScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	classScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	classScroll.Parent = content
	do
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = classScroll
	end

	for idx, cls in ipairs(RaceConfig.BIKE_CLASSES) do
		local w = math.max(#cls.DisplayName * 7 + 10, 54)
		local btn = MakeButton({
			Name = "Class_" .. cls.Id,
			Size = UDim2.new(0, w, 1, -2),
			Bg = cls.Id == selectedClass and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
			Text = cls.DisplayName, Font = Enum.Font.Gotham,
			Cr = 4, Parent = classScroll,
		})
		btn.LayoutOrder = idx
		classButtons[cls.Id] = btn

		btn.MouseButton1Click:Connect(function()
			selectedClass = cls.Id
			for id, b in pairs(classButtons) do
				b.BackgroundColor3 = id == selectedClass and CLR_ACCENT_BLUE or CLR_BG_TERTIARY
			end
		end)
	end

	local passwordToggle = MakeButton({
		Size = UDim2.new(0.3, 0, 0, 28),
		Position = UDim2.new(0.02, 0, 0, 275),
		Bg = CLR_BG_TERTIARY, Text = "Open Race",
		Cr = 4, Parent = content,
	})

	local passwordInput = Instance.new("TextBox")
	passwordInput.Size = UDim2.new(0.3, 0, 0, 28)
	passwordInput.Position = UDim2.new(0.35, 0, 0, 275)
	passwordInput.BackgroundColor3 = CLR_BG_TERTIARY
	passwordInput.BorderSizePixel = 0
	passwordInput.Text = ""
	passwordInput.PlaceholderText = "Password..."
	passwordInput.TextColor3 = CLR_TEXT_PRIMARY
	passwordInput.PlaceholderColor3 = CLR_TEXT_MUTED
	passwordInput.TextScaled = true
	passwordInput.Font = Enum.Font.Gotham
	passwordInput.Visible = false
	passwordInput.Parent = content
	ApplyCorner(passwordInput, 4)

	passwordToggle.MouseButton1Click:Connect(function()
		passwordEnabled = not passwordEnabled
		passwordToggle.Text = passwordEnabled and "Password" or "Open Race"
		passwordToggle.BackgroundColor3 = passwordEnabled and Colors.CUT_WARNING or CLR_BG_TERTIARY
		passwordInput.Visible = passwordEnabled
	end)

	passwordInput:GetPropertyChangedSignal("Text"):Connect(function()
		passwordText = passwordInput.Text
	end)

	local createButton = MakeButton({
		Size = UDim2.new(0.5, 0, 0, 44),
		Position = UDim2.new(0.25, 0, 1, -55),
		Bg = CLR_ACCENT_RED, Text = "CREATE RACE",
		Font = Enum.Font.GothamBlack, Cr = 10, Parent = content,
	})

	createButton.MouseButton1Click:Connect(function()
		if not selectedTrack then return end

		print("[MX-DEBUG] [RaceClient] CreateRace clicked | track:", selectedTrack.Id,
			"| laps:", selectedLaps, "| max:", selectedMax, "| pw:", passwordEnabled)

		createButton.Text = "Creating..."
		createButton.BackgroundColor3 = CLR_TEXT_MUTED

		local password = (passwordEnabled and passwordText ~= "") and passwordText or nil

		local ok, success, errOrId = pcall(function()
			return RequestHostRace:InvokeServer({
				TrackId = selectedTrack.Id, Laps = selectedLaps,
				MaxRacers = selectedMax, Password = password,
				BikeClass = selectedClass,
			})
		end)

		if ok and success then
			createButton.Text = "Created"
			createButton.BackgroundColor3 = CLR_ACCENT_GREEN
			task.delay(2, function()
				createButton.Text = "CREATE RACE"
				createButton.BackgroundColor3 = CLR_ACCENT_RED
			end)
			if State.HubOpen then ToggleHub() end
		else
			local msg = (not ok) and "Network error" or (errOrId or "Unknown error")
			createButton.Text = "ERROR" .. tostring(msg)
			createButton.BackgroundColor3 = CLR_ACCENT_RED
			task.delay(3, function()
				createButton.Text = "CREATE RACE"
				createButton.BackgroundColor3 = CLR_ACCENT_RED
			end)
		end
	end)
end

HubButton.MouseButton1Click:Connect(function()
	if State.IsSpec then StopSpectating() end
	HubPanel.Visible = not HubPanel.Visible
end)

HubCloseButton.MouseButton1Click:Connect(function()
	HubPanel.Visible = false
end)

-- Server sends GateSlots string-keyed (sparse arrays truncate over remotes);
-- convert back to numeric slot indices for the UI.
function MXFX.unpackGateSlots(gateSlots)
	local out = {}
	for k, v in pairs(gateSlots or {}) do
		local n = tonumber(k)
		if n then out[n] = v end
	end
	return out
end

local function ShowGateUI(gateCount, gateSlots, raceId)
	ClearChildren(GateScroll, { UIListLayout = true })
	print("[MX-DEBUG] [RaceClient] ShowGateUI |", gateCount, "slots | raceId:", raceId, "| existing children:", #GateScroll:GetChildren())

	MXFX.gateSlots = gateSlots
	MXFX.gateLocked = false

	for i = 1, gateCount do
		local btn = MakeButton({
			Size = UDim2.new(0, 56, 0.85, 0),
			Bg = Colors.GATE_AVAILABLE, Text = tostring(i),
			Font = Enum.Font.GothamBold, Cr = 6, Parent = GateScroll,
		})
		btn.LayoutOrder = i
		btn.Name = "Gate_" .. i

		if gateSlots and gateSlots[i] then
			if gateSlots[i] == LocalPlayer.UserId then
				btn.BackgroundColor3 = Colors.GATE_SELECTED
				btn.Text = i .. "\n(YOU)"
			else
				btn.BackgroundColor3 = Colors.GATE_TAKEN
				btn.BackgroundTransparency = 0.65
				btn.TextTransparency = 0.7
				btn.AutoButtonColor = false
				btn.Active = false
				btn.Selectable = false
				local occupant = Players:GetPlayerByUserId(gateSlots[i])
				btn.Text = i .. "\n" .. (occupant and occupant.Name or "?")
			end
		end

		btn.MouseButton1Click:Connect(function()
			if MXFX.gateLocked then return end
			if MXFX.gateSlots and MXFX.gateSlots[i] and MXFX.gateSlots[i] ~= LocalPlayer.UserId then return end
			MXFX.gateLocked = true
			print("[MX-DEBUG] [RaceClient] Gate", i, "clicked")
			SelectGateEvent:FireServer({ RaceId = raceId, Slot = i })
			State.Gate = i
		end)
	end

	GatePanel.Visible = true
	GateTitleLabel.Visible = true
	GateTimerLabel.Visible = true
	GateScroll.Visible = true
	GatePanel.Size = UDim2.new(0.6, 0, 0, 120)
end

local function CollapseToHintOnly()
	GatePanel.Visible = false
end

local function UpdateGateSlots(gateSlots)
	MXFX.gateSlots = gateSlots
	for _, btn in ipairs(GateScroll:GetChildren()) do
		if btn:IsA("TextButton") then
			local slot = tonumber(btn.Name:match("%d+"))
			if slot then
				if gateSlots and gateSlots[slot] then
					if gateSlots[slot] == LocalPlayer.UserId then
						btn.BackgroundColor3 = Colors.GATE_SELECTED
						btn.BackgroundTransparency = 0
						btn.TextTransparency = 0
						btn.AutoButtonColor = true
						btn.Active = true
						btn.Selectable = true
						btn.Text = slot .. "\n(YOU)"
					else
						btn.BackgroundColor3 = Colors.GATE_TAKEN
						btn.BackgroundTransparency = 0.65
						btn.TextTransparency = 0.7
						btn.AutoButtonColor = false
						btn.Active = false
						btn.Selectable = false
						local occupant = Players:GetPlayerByUserId(gateSlots[slot])
						btn.Text = slot .. "\n" .. (occupant and occupant.Name or "?")
					end
				else
					btn.BackgroundColor3 = Colors.GATE_AVAILABLE
					btn.BackgroundTransparency = 0
					btn.TextTransparency = 0
					btn.AutoButtonColor = true
					btn.Active = true
					btn.Selectable = true
					btn.Text = tostring(slot)
				end
			end
		end
	end
end

local function HideGateUI()
	MXFX.gateSlots = nil
	MXFX.gateLocked = false
	GatePanel.Visible = false
	GateScroll.Visible = true
	GateTitleLabel.Visible = true
	GateTimerLabel.Visible = true
	GatePanel.Size = UDim2.new(0.6, 0, 0, 120)
	State.Gate = nil
end

local function ResetTrafficLights()
	UI.LightRed.BackgroundColor3    = Colors.LIGHT_OFF
	UI.LightYellow.BackgroundColor3 = Colors.LIGHT_OFF
	UI.LightGreen.BackgroundColor3  = Colors.LIGHT_OFF
end

local function SetTrafficLight(color)
	ResetTrafficLights()
	if color == "RED" then
		UI.LightRed.BackgroundColor3 = Colors.LIGHT_RED
	elseif color == "YELLOW" then
		UI.LightRed.BackgroundColor3    = Colors.LIGHT_RED
		UI.LightYellow.BackgroundColor3 = Colors.LIGHT_YELLOW
	elseif color == "GREEN" then
		UI.LightGreen.BackgroundColor3 = Colors.LIGHT_GREEN
	end
end

local PhaseBannerLabels = {
	ENTRY_TIMER       = "INTERMISSION",
	GATE_SELECT_TIMER = "GATE PICK",
	PITBOARD          = "STARTING",
	GRACE_TIMER       = "GRACE",
}

local function ShowPhaseBanner(eventName, remaining)
	local label = PhaseBannerLabels[eventName] or eventName
	UI.PhaseBanner.Visible = true
	UI.PhaseBannerLabel.Text = string.format("%s %ds", label, remaining or 0)

	if remaining and remaining <= 5 then
		UI.PhaseBannerLabel.TextColor3 = CLR_ACCENT_RED
	elseif remaining and remaining <= 10 then
		UI.PhaseBannerLabel.TextColor3 = Colors.CUT_WARNING
	else
		UI.PhaseBannerLabel.TextColor3 = CLR_TEXT_PRIMARY
	end
end

local function HidePhaseBanner() UI.PhaseBanner.Visible = false end

local function ShowCountdownNumber(number)
	UI.CountdownOverlay.Visible = true
	UI.LightPanel.Visible = true

	if number > 0 then
		UI.PitboardText.Visible = true
		UI.PitboardText.Text = tostring(number)
		UI.PitboardText.TextColor3 = CLR_TEXT_PRIMARY
		UI.PitboardText.TextTransparency = 0
		PlaySound("Beep")
		Tween(UI.PitboardText, { TextTransparency = 0.3 }, 0.8):Play()
	elseif number == 0 then
		UI.PitboardText.Text = "GO!"
		UI.PitboardText.TextColor3 = Colors.LIGHT_GREEN
		UI.PitboardText.TextTransparency = 0
		PlaySound("Gate")
		task.delay(1.5, function()
			UI.CountdownOverlay.Visible = false
			UI.PitboardText.Visible = false
			UI.LightPanel.Visible = false
			ResetTrafficLights()
		end)
	end
end

local function HideCountdown()
	UI.CountdownOverlay.Visible = false
	UI.PitboardText.Visible = false
	UI.LightPanel.Visible = false
	ResetTrafficLights()
end

local timerConnection = nil
local lapStartTime = 0
local lastTimerUpdate = 0

local function UpdateRetryButtonVisibility()
	local shouldShow = State.IsRacing
		and not State.IsFin
		and not State.IsDNF
		and not State.IsSpec
		and HUD.Visible
	RetryButton.Visible = shouldShow
end

local function ShowHUD(totalLaps)
	State.TotalLaps = totalLaps or State.TotalLaps or 0
	State.Lap = 0
	State.Pos = 0

	PositionDisplay.Text = "-"
	TimerLabel.Text = "0:00.000"
	BestLapLabel.Text = "Best: -"
	CurrentLapLabel.Text = "Lap: 0:00.000"
	UI.FlagImage.Visible = false
	PenaltyPopup.Visible = false
	ToastLabel.Visible = false
	UI.CheckpointFill.Size = UDim2.new(0, 0, 1, 0)

	HUD.Visible = true
	UI.StandingsPanel.Visible = true
	State.StartTime = tick()
	lapStartTime = tick()
	lastTimerUpdate = 0

	UpdateRetryButtonVisibility()

	print("[MX-DEBUG] [RaceClient] HUD shown | total laps:", State.TotalLaps)

	if timerConnection then timerConnection:Disconnect() end

	timerConnection = RunService.RenderStepped:Connect(function()
		if not (State.IsRacing and State.StartTime > 0) then return end
		local now = tick()
		if now - lastTimerUpdate < 0.1 then return end
		lastTimerUpdate = now
		TimerLabel.Text = RaceUtil.FormatTime(now - State.StartTime)
		CurrentLapLabel.Text = "Lap: " .. RaceUtil.FormatTime(now - lapStartTime)
	end)
end

local function HideHUD()
	HUD.Visible = false
	UI.StandingsPanel.Visible = false
	RetryButton.Visible = false
	if timerConnection then
		timerConnection:Disconnect()
		timerConnection = nil
	end
end

local function UpdateLap(lap, total, lapTime, bestTime)
	State.Lap = lap
	State.TotalLaps = total
	lapStartTime = tick()
	UI.CheckpointFill.Size = UDim2.new(0, 0, 1, 0)

	if bestTime then
		State.BestLap = bestTime
		BestLapLabel.Text = "Best: " .. RaceUtil.FormatTime(bestTime)
	end

	if lapTime then
		PlaySound("Lap")
		local isPB = bestTime and lapTime <= bestTime
		local lapText = "Lap " .. (lap - 1) .. ": " .. RaceUtil.FormatTime(lapTime)
			.. (isPB and " BEST" or "")

		MXFX.toastGen += 1
		local myGen = MXFX.toastGen
		if MXFX.toastTween then MXFX.toastTween:Cancel(); MXFX.toastTween = nil end
		ToastLabel.Text = lapText
		ToastLabel.TextColor3 = isPB and CLR_IMPROVING or CLR_TEXT_PRIMARY
		ToastLabel.Visible = true
		ToastLabel.TextTransparency = 0

		task.delay(RaceConfig.UI.LAP_TIME_DISPLAY, function()
			if MXFX.toastGen ~= myGen then return end
			local fade = Tween(ToastLabel, { TextTransparency = 1 }, RaceConfig.UI.NOTIFICATION_FADE)
			MXFX.toastTween = fade
			fade:Play()
			fade.Completed:Once(function()
				if MXFX.toastGen ~= myGen then return end
				ToastLabel.Visible = false
				ToastLabel.TextTransparency = 0
			end)
		end)
	end
end

local function UpdatePosition(position, total)
	State.Pos = position
	State.TotalR = total
	PositionDisplay.Text = RaceUtil.FormatPosition(position)
	PositionDisplay.TextColor3 =
		position == 1 and CLR_GOLD
		or position == 2 and CLR_SILVER
		or position == 3 and CLR_BRONZE
		or CLR_TEXT_PRIMARY
end

local function DetectGapDelta(userId, currentGapText)
	if not userId or not currentGapText or currentGapText == "" then return nil end
	if currentGapText == "LEADER" or currentGapText == "---" then return nil end

	local newSec = RaceUtil.ParseTimeStr(currentGapText:gsub("^%+", ""))
	if not newSec then return nil end

	local prevSec = State.LastGapByUserId[userId]
	State.LastGapByUserId[userId] = newSec

	if not prevSec then return nil end

	local diff = newSec - prevSec
	if diff < -0.05 then return "improving"
	elseif diff > 0.05 then return "falling"
	else return "same" end
end

local function UpdateStandings(positionData)
	if not positionData or not positionData.Positions then return end

	local positions = positionData.Positions
	local isPreRace = positionData.IsPreRace == true

	local headerLap = 0
	local headerTotal = State.TotalLaps or 0

	if not State.IsSpec and not State.IsDNF and State.IsRacing and not isPreRace then
		headerLap = math.max(1, State.Lap or 1)
	else
		local leader = positions[1]
		if leader then headerLap = math.max(1, leader.Lap or 1) end
	end

	if isPreRace then headerLap = math.max(1, headerLap) end

	UI.StandingsLapHeader.Text = string.format("LAP %d / %d", headerLap, headerTotal)

	if State.IsSpec then
		State.SpecRacers = {}
		for _, e in ipairs(positions) do
			if not e.Finished and not e.DNF and e.UserId then
				State.SpecRacers[#State.SpecRacers + 1] = { UserId = e.UserId, Name = e.Name }
			end
		end
	end

	ClearChildren(UI.StandingsScroll, { UIListLayout = true, UIPadding = true })

	for idx, entry in ipairs(positions) do
		local row = MakeFrame({
			Size = UDim2.new(1, -4, 0, 24),
			Bg = idx % 2 == 0 and CLR_BG_SECONDARY or CLR_BG_TERTIARY,
			BgT = 0.3, Cr = 4, Parent = UI.StandingsScroll,
		})
		row.LayoutOrder = idx

		local isLocal = entry.UserId == LocalPlayer.UserId
		if isLocal then
			row.BackgroundColor3 = CLR_ACCENT_BLUE
			row.BackgroundTransparency = 0.6
		end

		local posColor = entry.DNF and CLR_ACCENT_RED
			or entry.Position == 1 and CLR_GOLD
			or entry.Position == 2 and CLR_SILVER
			or entry.Position == 3 and CLR_BRONZE
			or CLR_TEXT_MUTED

		MakeLabel({
			Size = UDim2.new(0.08, 0, 1, 0),
			Position = UDim2.new(0.02, 0, 0, 0),
			Text = entry.DNF and "-" or tostring(entry.Position or "-"),
			TC = posColor, Font = Enum.Font.GothamBold, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.35, 0, 1, 0),
			Position = UDim2.new(0.11, 0, 0, 0),
			Text = entry.Name or "?",
			TC = isLocal and CLR_TEXT_PRIMARY or CLR_TEXT_SECOND,
			Font = isLocal and Enum.Font.GothamBold or Enum.Font.Gotham,
			XA = Enum.TextXAlignment.Left, Parent = row,
		})

		local gapText = entry.Gap or ""
		local gapColor = CLR_TEXT_SECOND
		if entry.DNF then gapText, gapColor = "DNF", CLR_ACCENT_RED
		elseif entry.Finished then gapText, gapColor = entry.TotalTime or "", CLR_ACCENT_GREEN
		elseif gapText == "LEADER" then gapColor = CLR_GOLD
		elseif gapText == "---" then gapColor = CLR_TEXT_MUTED
		end

		if not entry.DNF and not entry.Finished and not isPreRace
			and gapText ~= "" and gapText ~= "LEADER" and gapText ~= "---" then
			local direction = DetectGapDelta(entry.UserId, gapText)
			if direction == "improving" then gapColor = CLR_IMPROVING
			elseif direction == "falling" then gapColor = CLR_FALLING
			end
		end

		MakeLabel({
			Size = UDim2.new(0.27, 0, 1, 0),
			Position = UDim2.new(0.47, 0, 0, 0),
			Text = gapText, TC = gapColor,
			Font = Enum.Font.GothamBold, Parent = row,
		})

		local intText = entry.GapToNext or ""
		local intColor = CLR_TEXT_MUTED
		if entry.DNF or entry.Finished or isPreRace then
			intText = ""
		elseif intText == "-" or intText == "---" then
			intColor = CLR_TEXT_MUTED
		else
			intColor = CLR_TEXT_SECOND
		end

		MakeLabel({
			Size = UDim2.new(0.23, 0, 1, 0),
			Position = UDim2.new(0.75, 0, 0, 0),
			Text = intText, TC = intColor,
			Font = Enum.Font.Gotham, Parent = row,
		})
	end
end

local function ShowPenalty(penaltyType, data)
	MXFX.penaltyGen += 1
	local myGen = MXFX.penaltyGen
	if MXFX.penaltyTween then MXFX.penaltyTween:Cancel() end

	PenaltyPopup.Visible = true
	PenaltyPopup.TextTransparency = 0

	if penaltyType == "CUT" then
		local cuts = data.CutCount or 0
		local maxCuts = data.MaxCuts or RaceConfig.MAX_CUTS_BEFORE_DNF
		local isFinal = cuts >= (maxCuts - 1)

		PenaltyPopup.Text = isFinal
			and "FINAL WARNING - NEXT CUT = DNF"
			or ("TRACK CUT (" .. cuts .. " / " .. maxCuts .. ")")
		PenaltyPopup.TextColor3 = isFinal and Colors.DNF_ALERT or Colors.CUT_WARNING
		PlaySound("Cut")

	elseif penaltyType == "DNF" then
		PenaltyPopup.Text = "DNF - " .. (data.Reason or "Did not finish")
		PenaltyPopup.TextColor3 = Colors.DNF_ALERT
		PlaySound("Cut")
		State.IsDNF = true
		task.delay(5, function()
			if MXFX.penaltyGen ~= myGen then return end
			PenaltyPopup.Visible = false
		end)
		return

	elseif penaltyType == "FALSE_START" then
		PenaltyPopup.Text = "FALSE START"
		PenaltyPopup.TextColor3 = Colors.DNF_ALERT
		PlaySound("FalseStart")
	end

	task.delay(RaceConfig.UI.PENALTY_DISPLAY_TIME, function()
		if MXFX.penaltyGen ~= myGen then return end
		MXFX.penaltyTween = Tween(PenaltyPopup, { TextTransparency = 1 }, RaceConfig.UI.NOTIFICATION_FADE)
		MXFX.penaltyTween:Play()
		MXFX.penaltyTween.Completed:Once(function()
			-- Completed also fires on Cancel(): without the gen check a
			-- cancelled fade hides the penalty that was just shown.
			if MXFX.penaltyGen ~= myGen then return end
			PenaltyPopup.Visible = false
			PenaltyPopup.TextTransparency = 0
		end)
	end)
end

local function ShowFlag(flagType)
	MXFX.flagGen += 1
	local myGen = MXFX.flagGen
	UI.FlagImage.Visible = true
	UI.FlagImage.ImageTransparency = 0
	UI.FlagImage.ImageColor3 = Color3.new(1, 1, 1)

	if flagType == "WHITE" then
		UI.FlagImage.Image = RaceConfig.UI.FLAG_WHITE
		PlaySound("LastLap")
		task.spawn(function()
			for _ = 1, 6 do
				if MXFX.flagGen ~= myGen then return end
				UI.FlagImage.ImageTransparency = 0.5; task.wait(0.3)
				if MXFX.flagGen ~= myGen then return end
				UI.FlagImage.ImageTransparency = 0; task.wait(0.3)
			end
		end)

	elseif flagType == "CHECKERED" then
		UI.FlagImage.Image = RaceConfig.UI.FLAG_CHECKERED
		task.spawn(function()
			for _ = 1, 10 do
				if MXFX.flagGen ~= myGen then return end
				UI.FlagImage.ImageTransparency = 0.3; task.wait(0.2)
				if MXFX.flagGen ~= myGen then return end
				UI.FlagImage.ImageTransparency = 0; task.wait(0.2)
			end
		end)

	elseif flagType == "FINISH" then
		UI.FlagImage.Image = RaceConfig.UI.FLAG_CHECKERED
		UI.FlagImage.ImageColor3 = CLR_GOLD
		PlaySound("Finish")
	end
end

local function HideFlag()
	MXFX.flagGen += 1
	UI.FlagImage.Visible = false
	UI.FlagImage.ImageTransparency = 0
	UI.FlagImage.ImageColor3 = Color3.new(1, 1, 1)
end

ShowToast = function(text, color, duration)
	MXFX.toastGen += 1
	local myGen = MXFX.toastGen
	-- Kill any in-flight fade or the new toast renders mid-fade/invisible.
	if MXFX.toastTween then MXFX.toastTween:Cancel(); MXFX.toastTween = nil end
	ToastLabel.Text = text
	ToastLabel.TextColor3 = color or CLR_TEXT_PRIMARY
	ToastLabel.Visible = true
	ToastLabel.TextTransparency = 0

	task.delay(duration or 3, function()
		if MXFX.toastGen ~= myGen then return end
		local fade = Tween(ToastLabel, { TextTransparency = 1 }, RaceConfig.UI.NOTIFICATION_FADE)
		MXFX.toastTween = fade
		fade:Play()
		fade.Completed:Once(function()
			if MXFX.toastGen ~= myGen then return end
			ToastLabel.Visible = false
			ToastLabel.TextTransparency = 0
		end)
	end)
end

local function ShowDnfBanner(reason)
	print("[MX-DEBUG] [RaceClient] ShowDnfBanner |", reason)

	UI.DnfBanner.Visible = true
	UI.DnfBanner.BackgroundTransparency = 0.05
	UI.DnfBannerTitle.TextTransparency = 0
	UI.DnfBannerReason.TextTransparency = 0
	UI.DnfBannerReason.Text = reason or "Did not finish"

	PlaySound("DnfAlert")

	local duration = RaceConfig.UI.DNF_BANNER_DURATION or 5

	task.delay(duration, function()
		print("[MX-DEBUG] [RaceClient] DnfBanner fading after", duration, "s")
		local fade1 = Tween(UI.DnfBanner, { BackgroundTransparency = 1 }, 0.5)
		local fade2 = Tween(UI.DnfBannerTitle, { TextTransparency = 1 }, 0.5)
		local fade3 = Tween(UI.DnfBannerReason, { TextTransparency = 1 }, 0.5)
		fade1:Play(); fade2:Play(); fade3:Play()
		fade1.Completed:Once(function() UI.DnfBanner.Visible = false end)
	end)
end

local function ShowPbToast(lapTime, lap)
	print("[MX-DEBUG] [RaceClient] ShowPbToast | lap:", lap, "| time:", lapTime)

	UI.PbToastDetail.Text = string.format("%s   (Lap %d)",
		RaceUtil.FormatTime(lapTime), lap or 0)

	UI.PbToast.Visible = true
	UI.PbToast.BackgroundTransparency = 0.1
	UI.PbToastTitle.TextTransparency = 0
	UI.PbToastDetail.TextTransparency = 0

	PlaySound("PersonalBest")

	task.delay(4, function()
		print("[MX-DEBUG] [RaceClient] PbToast fading")
		local fade1 = Tween(UI.PbToast, { BackgroundTransparency = 1 }, 0.5)
		local fade2 = Tween(UI.PbToastTitle, { TextTransparency = 1 }, 0.5)
		local fade3 = Tween(UI.PbToastDetail, { TextTransparency = 1 }, 0.5)
		fade1:Play(); fade2:Play(); fade3:Play()
		fade1.Completed:Once(function() UI.PbToast.Visible = false end)
	end)
end

local function StartRetryCooldownVisual()
	local cooldown = RaceConfig.RETRY.COOLDOWN or 0.2
	local origBg = Colors.CUT_WARNING
	local origText = "RETRY"

	RetryButton.BackgroundColor3 = CLR_TEXT_MUTED
	RetryButton.Text = "..."
	RetryButton.AutoButtonColor = false

	task.delay(cooldown, function()
		RetryButton.BackgroundColor3 = origBg
		RetryButton.Text = origText
		RetryButton.AutoButtonColor = true
	end)
end

RetryButton.MouseButton1Click:Connect(function()
	local now = tick()
	local cooldown = RaceConfig.RETRY.COOLDOWN or 0.2

	if (now - State.LastRetryTick) < cooldown then
		print("[MX-DEBUG] [RaceClient] Retry click rejected | cooldown active |",
			string.format("%.2fs since last", now - State.LastRetryTick))
		return
	end

	if not State.IsRacing or State.IsFin or State.IsDNF or State.IsSpec then
		print("[MX-DEBUG] [RaceClient] Retry click rejected | not actively racing")
		return
	end

	State.LastRetryTick = now
	print("[MX-DEBUG] [RaceClient] Retry clicked - firing server")
	RetryRaceEvent:FireServer()
	StartRetryCooldownVisual()
end)

local HideResults
local LeaveAndReset

local function ShowResults(resultsData)
	if not resultsData or not resultsData.Results then return end
	print("[MX-DEBUG] [RaceClient] ShowResults |", #resultsData.Results, "results")

	ClearChildren(UI.ResultsScroll, { UIListLayout = true, UIPadding = true })

	UI.ResultsTitle.Text = (resultsData.TrackName or "RACE") .. " - RESULTS"

	if resultsData.FastestLap then
		local fl = resultsData.FastestLap
		local flText = "Fastest: " .. fl.PlayerName .. " - " .. fl.Time .. " (Lap " .. fl.Lap .. ")"
		if fl.IsTrackRecord then
			flText = "NEW RECORD - " .. flText
			UI.FastestLapLabel.TextColor3 = CLR_ACCENT_RED
		else
			UI.FastestLapLabel.TextColor3 = CLR_GOLD
		end
		UI.FastestLapLabel.Text = flText
		UI.FastestLapLabel.Visible = true
	else
		UI.FastestLapLabel.Visible = false
	end

	local headerRow = MakeFrame({
		Size = UDim2.new(1, -4, 0, 22),
		Bg = Color3.fromRGB(20, 20, 28), Cr = 4, Parent = UI.ResultsScroll,
	})
	headerRow.LayoutOrder = 0

	local headers = {
		{ "Pos", 0.01, 0.07 }, { "Name", 0.09, 0.30 },
		{ "Time", 0.41, 0.20 }, { "Best", 0.62, 0.13 },
		{ "Laps", 0.76, 0.06 }, { "Cuts", 0.83, 0.07 }, { "Pen", 0.91, 0.08 },
	}

	for _, h in ipairs(headers) do
		MakeLabel({
			Size = UDim2.new(h[3], 0, 1, 0),
			Position = UDim2.new(h[2], 0, 0, 0),
			Text = h[1], TC = CLR_TEXT_MUTED,
			Font = Enum.Font.GothamBold,
			XA = Enum.TextXAlignment.Left, Parent = headerRow,
		})
	end

	local leaderTotalSec = nil
	for _, r in ipairs(resultsData.Results) do
		if not r.DNF and r.Position == 1 then
			leaderTotalSec = RaceUtil.ParseTimeStr(r.TotalTime)
			break
		end
	end

	for idx, result in ipairs(resultsData.Results) do
		local isDNF = result.DNF
		local isLocal = result.UserId == LocalPlayer.UserId

		local row = MakeFrame({
			Size = UDim2.new(1, -4, 0, 32),
			Bg = isLocal and Colors.LOCAL_PLAYER_HIGHLIGHT
				or (idx % 2 == 0 and CLR_BG_SECONDARY or CLR_BG_TERTIARY),
			Cr = 4, Parent = UI.ResultsScroll,
		})
		row.LayoutOrder = idx

		local posColor = result.Placeholder and CLR_TEXT_MUTED
			or isDNF and Colors.DNF_ALERT
			or result.Position == 1 and CLR_GOLD
			or result.Position == 2 and CLR_SILVER
			or result.Position == 3 and CLR_BRONZE
			or CLR_TEXT_MUTED

		MakeLabel({
			Size = UDim2.new(0.07, 0, 1, 0),
			Position = UDim2.new(0.01, 0, 0, 0),
			Text = result.Placeholder and "—" or (isDNF and "DNF" or RaceUtil.FormatPosition(result.Position)),
			TC = posColor, Font = Enum.Font.GothamBold, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.30, 0, 1, 0),
			Position = UDim2.new(0.09, 0, 0, 0),
			Text = result.PlayerName or "?",
			TC = isLocal and CLR_ACCENT_BLUE or CLR_TEXT_PRIMARY,
			Font = isLocal and Enum.Font.GothamBold or Enum.Font.Gotham,
			XA = Enum.TextXAlignment.Left, Parent = row,
		})

		local timeText, timeColor
		if result.Placeholder then
			timeText, timeColor = result.TotalTime or "—", CLR_TEXT_MUTED
		elseif isDNF then
			timeText, timeColor = "-", Colors.DNF_ALERT
		elseif result.Position == 1 then
			timeText, timeColor = result.TotalTime or "-", CLR_GOLD
		else
			local mySec = RaceUtil.ParseTimeStr(result.TotalTime)
			timeText = (mySec and leaderTotalSec)
				and RaceUtil.FormatDelta(mySec - leaderTotalSec)
				or (result.TotalTime or "-")
			timeColor = CLR_TEXT_SECOND
		end

		MakeLabel({
			Size = UDim2.new(0.20, 0, 1, 0),
			Position = UDim2.new(0.41, 0, 0, 0),
			Text = timeText, TC = timeColor,
			Font = Enum.Font.GothamBold, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.13, 0, 1, 0),
			Position = UDim2.new(0.62, 0, 0, 0),
			Text = result.BestLap or "-",
			TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.06, 0, 1, 0),
			Position = UDim2.new(0.76, 0, 0, 0),
			Text = tostring(result.Laps or 0),
			TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = row,
		})

		MakeLabel({
			Size = UDim2.new(0.07, 0, 1, 0),
			Position = UDim2.new(0.83, 0, 0, 0),
			Text = (result.Cuts and result.Cuts > 0) and ("Cuts: " .. result.Cuts) or "",
			TC = Colors.CUT_WARNING, Font = Enum.Font.Gotham, Parent = row,
		})

		local penaltyText = ""
		if result.PositionPenalty and result.PositionPenalty > 0 then
			penaltyText = "+" .. result.PositionPenalty .. "p"
		end
		if result.FalseStart then
			penaltyText = penaltyText .. (penaltyText ~= "" and " " or "") .. "FS"
		end

		MakeLabel({
			Size = UDim2.new(0.08, 0, 1, 0),
			Position = UDim2.new(0.91, 0, 0, 0),
			Text = penaltyText, TC = CLR_ACCENT_RED,
			Font = Enum.Font.Gotham, Parent = row,
		})
	end

	UI.ResultsBoard.Visible = true
	UI.ResultsBoard.BackgroundTransparency = 0
end

HideResults = function()
	if not UI.ResultsBoard.Visible then return end
	print("[MX-DEBUG] [RaceClient] Hiding results board")
	local fade = Tween(UI.ResultsBoard, { BackgroundTransparency = 1 }, 0.3)
	fade:Play()
	fade.Completed:Once(function()
		UI.ResultsBoard.Visible = false
		UI.ResultsBoard.BackgroundTransparency = 0
	end)
end

UI.ResultsCloseButton.MouseButton1Click:Connect(function()
	print("[MX-DEBUG] [RaceClient] Results close button clicked")
	HideResults()
	if State.RaceId then
		LeaveRaceEvent:FireServer()
	end
	if LeaveAndReset then LeaveAndReset() end
end)

local freeCamConnection = nil

local function SaveCamera()
	if Camera.CameraType == Enum.CameraType.Scriptable then return end
	State.OrgCamType = Camera.CameraType
	State.OrgCamSub = Camera.CameraSubject
end

local function RestoreCamera()
	local _t = State.OrgCamType
	if _t == nil or _t == Enum.CameraType.Scriptable then _t = Enum.CameraType.Custom end
	Camera.CameraType = _t
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local sub = humanoid
	if not sub and State.OrgCamSub and State.OrgCamSub.Parent then sub = State.OrgCamSub end
	Camera.CameraSubject = sub
end


local function SpectatePlayer(userId)
	local target = Players:GetPlayerByUserId(userId)
	if not target or not target.Character then return end

	print("[MX-DEBUG] [RaceClient] Spectating:", target.Name)
	State.SpecTarget = userId
	SpectatorName.Text = target.Name
	SaveCamera()
	Camera.CameraType = Enum.CameraType.Custom
	Camera.CameraSubject = target.Character:FindFirstChildOfClass("Humanoid") or target.Character
end

local StartSpectating
State.LastRaceSpectateButton.MouseButton1Click:Connect(function()
	if State.LastRaceId then
		State.LastRaceSpectateButton.Visible = false
		StartSpectating(State.LastRaceId)
	end
end)

StartSpectating = function(raceId)
	print("[MX-DEBUG] StartSpectating called | IsSpec:", State.IsSpec, "| RaceId:", State.RaceId, "| newRaceId:", raceId)
	State.IsSpec = true
	State.RaceId = raceId
	HidePhaseBanner()
	if not State.IsRacing then HideHUD() end
	SpectatorHUD.Visible = true
	UpdateRetryButtonVisibility()
	do
		local _ok, _controls = pcall(function()
			local _ps = LocalPlayer:FindFirstChild("PlayerScripts")
			local _pm = _ps and _ps:FindFirstChild("PlayerModule")
			return _pm and require(_pm):GetControls()
		end)
		if _ok and _controls then _controls:Disable() end
	end
	do
		local _hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if _hum then _hum.WalkSpeed = 0; _hum.JumpPower = 0; _hum.JumpHeight = 0 end
	end
	do
		local _hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if _hrp then pcall(function() _hrp.Anchored = true end) end
	end
	if State._specCharAddedConn then State._specCharAddedConn:Disconnect() end
	State._specCharAddedConn = LocalPlayer.CharacterAdded:Connect(function(_char)
		if not State.IsSpec then return end
		task.wait(0.2)
		if not State.IsSpec then return end
		local _hrp = _char:FindFirstChild("HumanoidRootPart") or _char:WaitForChild("HumanoidRootPart", 3)
		if _hrp then pcall(function() _hrp.Anchored = true end) end
		local _hum = _char:FindFirstChildOfClass("Humanoid")
		if _hum then _hum.WalkSpeed = 0; _hum.JumpPower = 0; _hum.JumpHeight = 0 end
		pcall(function()
			local _ps = LocalPlayer:FindFirstChild("PlayerScripts")
			local _pm = _ps and _ps:FindFirstChild("PlayerModule")
			local _c = _pm and require(_pm):GetControls()
			if _c then _c:Disable() end
		end)
	end)
	print("[MX-DEBUG] [RaceClient] StartSpectating race:", raceId)
	SpectateRequest:FireServer({ RaceId = raceId, Action = "START" })
	SpectateRequest:FireServer({ RaceId = raceId, Action = "GET_RACERS" })
end

StopSpectating = function()
	print("[MX-DEBUG] [RaceClient] StopSpectating")
	State._unspectating = true

	State.FreeCam = false
	LocalPlayer:SetAttribute("RaceFreeCamActive", false)
	MXFX.freeCamRunning = false
	if freeCamConnection then freeCamConnection:Disconnect(); freeCamConnection = nil end
	if State._freeCamRmbDown then State._freeCamRmbDown:Disconnect(); State._freeCamRmbDown = nil end
	if State._freeCamRmbUp   then State._freeCamRmbUp:Disconnect();   State._freeCamRmbUp   = nil end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	FreeCamButton.BackgroundColor3 = CLR_BG_TERTIARY

	State.IsSpec = false
	State.IsRacing = false
	State.LastSpectateClickTick = 0
	SpectatorHUD.Visible = false
	SpectatorDropdown.Visible = false
	HideHUD()

	if State._specCharAddedConn then State._specCharAddedConn:Disconnect(); State._specCharAddedConn = nil end
	do
		local _hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if _hrp then pcall(function() _hrp.Anchored = false end) end
	end

	do
		local _ok, _controls = pcall(function()
			local _ps = LocalPlayer:FindFirstChild("PlayerScripts")
			local _pm = _ps and _ps:FindFirstChild("PlayerModule")
			return _pm and require(_pm):GetControls()
		end)
		if _ok and _controls then _controls:Enable() end
	end
	do
		local _hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if _hum then _hum.WalkSpeed = 16; _hum.JumpPower = 50; _hum.JumpHeight = 7.2 end
	end

	RestoreCamera()

	if State.RaceId then
		SpectateRequest:FireServer({ RaceId = State.RaceId, Action = "STOP" })
	end
	State.RaceId = nil
	State.SpecTarget = nil
	State._unspectating = false
	print("[MX-DEBUG] Spectate cooldown reset")
end

local function CycleSpectatorTarget()
	if State.RaceId then
		SpectateRequest:FireServer({
			RaceId = State.RaceId, Action = "CYCLE",
			CurrentTarget = State.SpecTarget,
		})
	end
end

local function PopulateSpectatorDropdown()
	ClearChildren(SpectatorDropdown, { UIListLayout = true, UIPadding = true })

	if #State.SpecRacers == 0 then
		SpectateRequest:FireServer({ RaceId = State.RaceId, Action = "GET_RACERS" })
		MakeLabel({
			Size = UDim2.new(1, 0, 0, 24), Text = "Loading racers...",
			TC = CLR_TEXT_MUTED, Font = Enum.Font.Gotham, Parent = SpectatorDropdown,
		})
		return
	end

	for idx, racer in ipairs(State.SpecRacers) do
		local btn = MakeButton({
			Size = UDim2.new(1, -6, 0, 28),
			Bg = racer.UserId == State.SpecTarget and CLR_ACCENT_BLUE or CLR_BG_TERTIARY,
			Text = racer.Name, Font = Enum.Font.Gotham,
			Cr = 4, Parent = SpectatorDropdown,
		})
		btn.LayoutOrder = idx

		btn.MouseButton1Click:Connect(function()
			print("[MX-DEBUG] [RaceClient] Dropdown pick:", racer.Name)
			SpectateRequest:FireServer({
				RaceId = State.RaceId, Action = "SELECT",
				TargetUserId = racer.UserId,
			})
			SpectatorDropdown.Visible = false
		end)
	end
end

local function ToggleSpectatorDropdown()
	SpectatorDropdown.Visible = not SpectatorDropdown.Visible
	if SpectatorDropdown.Visible then PopulateSpectatorDropdown() end
end

local function ToggleFreeCam()
	State.FreeCam = not State.FreeCam
	FreeCamButton.BackgroundColor3 = State.FreeCam and CLR_ACCENT_BLUE or CLR_BG_TERTIARY
	print("[MX-DEBUG] [RaceClient] FreeCam toggled:", State.FreeCam)

	if State.FreeCam then
		Camera.CameraType = Enum.CameraType.Scriptable
		LocalPlayer:SetAttribute("RaceFreeCamActive", true)
		MXFX.freeCamRunning = true
		local speed = 50
		local rotating = false
		local startLook = Camera.CFrame.LookVector
		local yaw   = math.atan2(-startLook.X, -startLook.Z)
		local pitch = math.asin(math.clamp(startLook.Y, -1, 1))

		State._freeCamRmbDown = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then return end
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				rotating = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end)
		State._freeCamRmbUp = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then
				rotating = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end)

		freeCamConnection = RunService.RenderStepped:Connect(function(dt)
			if not MXFX.freeCamRunning then return end
			if State._unspectating then return end

			if rotating then
				local d = UserInputService:GetMouseDelta()
				yaw   = yaw   - d.X * 0.005
				pitch = math.clamp(pitch - d.Y * 0.005, -math.pi/2 + 0.05, math.pi/2 - 0.05)
				local pos = Camera.CFrame.Position
				Camera.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			end

			local move = Vector3.zero

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += Camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= Camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= Camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += Camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.yAxis end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.yAxis end

			if move.Magnitude > 0 then Camera.CFrame += move.Unit * speed * dt end

			if not State.SpecTarget then
				ToggleFreeCam()
				return
			end
			local tp = Players:GetPlayerByUserId(State.SpecTarget)
			local hrp = tp and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local offset = Camera.CFrame.Position - hrp.Position
				if offset.Magnitude > 100 then
					local clamped = hrp.Position + offset.Unit * 100
					Camera.CFrame = CFrame.new(clamped) * Camera.CFrame.Rotation
				end
			end
		end)
	else
		LocalPlayer:SetAttribute("RaceFreeCamActive", false)
		MXFX.freeCamRunning = false
		if freeCamConnection then
			freeCamConnection:Disconnect()
			freeCamConnection = nil
		end
		if State._freeCamRmbDown then State._freeCamRmbDown:Disconnect(); State._freeCamRmbDown = nil end
		if State._freeCamRmbUp   then State._freeCamRmbUp:Disconnect();   State._freeCamRmbUp   = nil end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		if State.SpecTarget then SpectatePlayer(State.SpecTarget) else RestoreCamera() end
	end
end

PreviousButton.MouseButton1Click:Connect(CycleSpectatorTarget)
NextButton.MouseButton1Click:Connect(CycleSpectatorTarget)
SpectatorDropdownButton.MouseButton1Click:Connect(ToggleSpectatorDropdown)
FreeCamButton.MouseButton1Click:Connect(ToggleFreeCam)

if UserInputService.TouchEnabled then
	UI.StandingsPanel.Size = UDim2.new(0, 160, 0, -200)
	UI.StandingsPanel.Position = UDim2.new(1, -2, 0, -700)
	UI.StandingsPanel.AnchorPoint = Vector2.new(1, 0)
	RetryButton.Size = UDim2.new(0, 110, 0, 36)
	RetryButton.Position = UDim2.new(0, 642, 0, 150)
	RetryButton.AnchorPoint = Vector2.new(0.5, 0.5)

	-- The bottom third of a phone screen is thumbstick + MobileSupport
	-- throttle/brake territory: everything interactive moves to the top half.
	HubPanel.Size = UDim2.new(0.95, 0, 0.92, 0)
	GatePanel.Position = UDim2.new(0.2, 0, 0, 40)
	HostBeginButton.Position = UDim2.new(0.5, -130, 0, 170)
	State.HostBeginCountdownButton.Position = UDim2.new(0.5, -130, 0, 170)
	HostEndGateButton.Position = UDim2.new(0.5, -110, 0, 170)
	State.RaceInfoLabel.Position = UDim2.new(0.5, -120, 0, 232)
	State.LastRaceSpectateButton.Position = UDim2.new(0.5, -110, 0, 170)
end

LeaveToSpawnButton.Text = "Unspectate"
LeaveToSpawnButton.MouseButton1Click:Connect(function()
	print("[MX-DEBUG] [RaceClient] Unspectate clicked")
	-- Full reset, not bare StopSpectating: leaving DNF-spectate this way
	-- previously left every world gui hidden (spawner, topbar, crates).
	ResetState()
	HubButton.Visible = false
end)

SpectateUpdate.OnClientEvent:Connect(function(data)
	if not data then return end

	if data.Event == "FORCE_EXIT_SPECTATE" then
		print("[MX-DEBUG] [RaceClient] Server forced exit from spectate mode")
		-- Full reset, not just StopSpectating: after a DNF→spectate race this is
		-- the only exit, and IsDNF/IsFin/Locked must not leak into the next race.
		ResetState()
		HubButton.Visible = false
		return
	end

	if data.RacerList then
		print("[MX-DEBUG] [RaceClient] Received spectator racer list:", #data.RacerList, "racers")
		State.SpecRacers = data.RacerList
		if SpectatorDropdown.Visible then PopulateSpectatorDropdown() end
		return
	end

	if data.Event == "TARGET_LEFT" then
		if State.IsSpec and State.SpecTarget == data.UserId then
			CycleSpectatorTarget()
		end
		return
	end

	if data.TargetUserId then
		-- Ignore late packets after unspectating; exit freecam so the
		-- RenderStepped loop doesn't fight the new camera subject.
		if not State.IsSpec then return end
		if State.FreeCam then ToggleFreeCam() end
		SpectatePlayer(data.TargetUserId)
	end
end)

local ApplyVisibility, HidePlayerCharacter, HideBikeModel
do
	local function RestoreHidden()
		for _, cached in pairs(State.Hidden) do
			local model = cached.Character or cached.BikeModel
			if model and model.Parent then
				for _, part in ipairs(model:GetDescendants()) do
					if part:IsA("BasePart") then
						if cached.OriginalTransparency then
							part.Transparency = cached.OriginalTransparency[part] or 0
						elseif cached.OriginalModifier then
							part.LocalTransparencyModifier = cached.OriginalModifier[part] or 0
						end
					elseif cached.EmitterEnabled and cached.EmitterEnabled[part] ~= nil then
						part.Enabled = cached.EmitterEnabled[part]
					end
				end
			end
		end
		State.Hidden = {}
	end

	HidePlayerCharacter = function(player)
		-- VISUAL HIDING REMOVED by request: the system was unreliable (players
		-- stuck invisible, dirt effects and bikes escaping the hide). Collision
		-- groups still keep racers physically separate from freeroamers — only
		-- the invisibility is gone. RestoreHidden still runs so anyone hidden
		-- by an older build gets restored.
		if true then return end
		if not player.Character then return end
		if player == LocalPlayer then return end
		local cached = State.Hidden[player.UserId]
		if cached then
			if cached.Character == player.Character then return end
			State.Hidden[player.UserId] = nil
		end

		local cache = { Character = player.Character, OriginalModifier = {}, EmitterEnabled = {} }

		for _, part in ipairs(player.Character:GetDescendants()) do
			if part:IsA("BasePart") then
				cache.OriginalModifier[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			elseif part:IsA("ParticleEmitter") or part:IsA("Trail") or part:IsA("Beam") then
				cache.EmitterEnabled[part] = part.Enabled
				part.Enabled = false
			end
		end

		State.Hidden[player.UserId] = cache
	end

	HideBikeModel = function(bikeModel, key)
		-- VISUAL HIDING REMOVED — see HidePlayerCharacter.
		if true then return end
		if not bikeModel or not bikeModel.Parent then return end
		-- Already hidden: re-caching would store transparency=1 as the "original".
		if State.Hidden[key] then return end
		local cache = { BikeModel = bikeModel, OriginalModifier = {}, EmitterEnabled = {} }
		for _, part in ipairs(bikeModel:GetDescendants()) do
			if part:IsA("BasePart") then
				cache.OriginalModifier[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			elseif part:IsA("ParticleEmitter") or part:IsA("Trail") or part:IsA("Beam") then
				cache.EmitterEnabled[part] = part.Enabled
				part.Enabled = false
			end
		end
		State.Hidden[key] = cache
	end

	local function IsRacerInPayload(visData, userId)
		if not visData then return false end
		if visData.RacerUserIds then
			if visData.RacerUserIds[userId] == true then return true end
			if visData.RacerUserIds[tostring(userId)] == true then return true end
		end
		if visData.RacerIdArray then
			for _, id in ipairs(visData.RacerIdArray) do
				if id == userId then return true end
			end
		end
		return false
	end

	ApplyVisibility = function(visData)
		if not visData then return end
		RestoreHidden()

		if not visData.Enabled then
			State.RacerIds = {}
			State.VisibilityActive = false
			State.LastRaceBikes = nil
			return
		end

		State.RacerIds = {}
		if visData.RacerIdArray then
			for _, id in ipairs(visData.RacerIdArray) do
				State.RacerIds[id] = true
			end
		elseif visData.RacerUserIds then
			for k, v in pairs(visData.RacerUserIds) do
				if v == true then
					local n = tonumber(k) or k
					State.RacerIds[n] = true
				end
			end
		end

		local isRacer     = visData.IsRacer == true
		local isSpectator = visData.IsSpectator == true
		local isOutsider  = visData.IsOutsider == true

		if not isRacer and not isSpectator and not isOutsider then
			isRacer = IsRacerInPayload(visData, LocalPlayer.UserId)
			isOutsider = not isRacer
		end

		local racerCount = 0
		for _ in pairs(State.RacerIds) do racerCount += 1 end
		print("[MX-DEBUG] [RaceClient] ApplyVisibility | racers:", racerCount,
			"| localRacer:", isRacer, "| spec:", isSpectator, "| outsider:", isOutsider)

		if isRacer or isSpectator then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer and not State.RacerIds[p.UserId] then
					HidePlayerCharacter(p)
				end
			end
			local raceBikes = {}
			if visData.RacerBikes then
				for _, bikeModel in pairs(visData.RacerBikes) do
					raceBikes[bikeModel] = true
				end
			end

			for _, child in ipairs(workspace:GetChildren()) do
				if child:IsA("Model") and child:FindFirstChildWhichIsA("VehicleSeat", true) then
					if not raceBikes[child] then
						-- Key by instance: duplicate-named bikes escaped Name-keyed hiding.
						HideBikeModel(child, child)
					end
				end
			end
		elseif isOutsider then
		end

		State.VisibilityActive = (isRacer or isSpectator)
		State.LastRaceBikes = visData.RacerBikes
	end

	VisibilityUpdate.OnClientEvent:Connect(ApplyVisibility)
end

do
	local function IsRaceBike(bikeModel)
		if not State.LastRaceBikes then return false end
		for _, m in pairs(State.LastRaceBikes) do
			if m == bikeModel then return true end
		end
		return false
	end

	local function HideIfNonRacer(player)
		if not State.VisibilityActive then return end
		if player == LocalPlayer then return end
		if State.RacerIds[player.UserId] then return end
		HidePlayerCharacter(player)
	end

	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function()
			task.wait(0.2)
			HideIfNonRacer(p)
		end)
	end)

	;(function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				p.CharacterAdded:Connect(function()
					task.wait(0.2)
					HideIfNonRacer(p)
				end)
			end
		end
	end)()

	workspace.ChildAdded:Connect(function(child)
		if not State.VisibilityActive then return end
		task.wait(0.1)
		if not child.Parent then return end
		if child:IsA("Model") and child:FindFirstChildWhichIsA("VehicleSeat", true) then
			if not IsRaceBike(child) then
				HideBikeModel(child, child)
			end
		end
	end)
end

-- Hide every unrelated ScreenGui while racing (freeroam spawner, teleport,
-- crates, settings…). Chat is CoreGui and stays visible. Chassis UIs
-- (Interface/Screen), the bike picker (mx), the admin panel and this
-- script's own gui stay. Restored by ResetState — the single exit path
-- every race end funnels through.
function MXFX.hideWorldUI()
	if MXFX.hiddenGuis then return end
	-- Blocklist, not allowlist: hiding "everything else" also killed Roblox's
	-- TouchGui, the wheelie button and the mobile sprint button.
	local hide = {
		SpawnerGui = true,
		teleport = true,
		["CrateUI PMX"] = true,
		RagdollButton = true,
		["Settings (NusaNex Tech)"] = true,
		AdvanceFirstPersonUI = true,
		-- The freeroam spawner opens from a TopbarIcon; the icon lives in the
		-- Icon library's own ScreenGuis, not in SpawnerGui.
		TopbarStandard = true,
		TopbarCentered = true,
	}
	MXFX.hiddenGuis = {}
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and hide[gui.Name] then
			MXFX.hiddenGuis[gui] = true
			gui.Enabled = false
		end
	end
end

function MXFX.restoreWorldUI()
	if not MXFX.hiddenGuis then return end
	for gui in pairs(MXFX.hiddenGuis) do
		if gui.Parent then gui.Enabled = true end
	end
	MXFX.hiddenGuis = nil
end

ResetState = function()
	print("[MX-DEBUG] [RaceClient] ResetState called")
	MXFX.restoreWorldUI()
	-- Stop spectating first: StopSpectating needs State.RaceId intact to
	-- send the server its STOP request before the resets below clear it.
	StopSpectating()
	State.Phase = nil
	State.IsRacing = false
	State.IsSpec = false
	State.IsFin = false
	State.IsDNF = false
	State.Lap = 0
	State.TotalLaps = 0
	State.Pos = 0
	State.TotalR = 0
	State.StartTime = 0
	State.BestLap = nil
	State.Gate = nil
	State.Locked = false
	State.SpecTarget = nil
	State.SpecRacers = {}
	State.FreeCam = false
	LocalPlayer:SetAttribute("RaceFreeCamActive", false)
	State.RaceId = nil
	State.HostUserId = nil
	State.HostType = nil
	State.LastGapByUserId = {}
	HostBeginButton.Visible = false
	HostEndGateButton.Visible = false
	LeaveRaceButton.Text = "LEAVE RACE"
	State.HostBeginCountdownButton.Visible = false
	LeaveRaceButton.Visible = false
	State.RaceInfoLabel.Visible = false
	State.MaxRacers = nil
	State.RacerCount = nil
	State.Password = nil
	State.PickerOpen = false
	State._pendingWaitingForHost = false
	if CloseBikePicker then CloseBikePicker() end

	HubButton.Visible = false
	UI.StandingsPanel.Visible = false

	HideHUD()
	HideGateUI()
	HideCountdown()
	HideFlag()
	if HideResults then HideResults() end
	HidePhaseBanner()

	if freeCamConnection then
		MXFX.freeCamRunning = false
		freeCamConnection:Disconnect()
		freeCamConnection = nil
	end
	FreeCamButton.BackgroundColor3 = CLR_BG_TERTIARY

	ApplyVisibility({ Enabled = false })

	print("[MX-DEBUG] [RaceClient] ResetState complete | DnfBanner.Visible:",
		UI.DnfBanner.Visible, "| PbToast.Visible:", UI.PbToast.Visible)
end

LeaveAndReset = function()
	ResetState()
end

LeaveRaceButton.MouseButton1Click:Connect(function()
	print("[MX-DEBUG] [RaceClient] Leave race button clicked")
	LeaveRaceEvent:FireServer()
	ResetState()
end)

RaceStateUpdate.OnClientEvent:Connect(function(data)
	if not data then return end
	local event = data.Event
	print("[MX-DEBUG] [RaceClient] RaceStateUpdate event:", event,
		"| raceId:", data.RaceId or "?")

	if event == "JOIN_SUCCESS" then
		State.RaceId = data.RaceId
		State.IsDNF = false
		State.IsFin = false
		State.Locked = false
		MXFX.hideWorldUI()
		if HideResults then HideResults() end
		if State.CloseAnnounce then State.CloseAnnounce(data.RaceId) end
		State.IsRacing = true
		State.TotalLaps = data.LapCount or State.TotalLaps or 0
		State.HostUserId = data.HostPlayerId
		State.HostType = data.HostType or State.HostType
		State.MaxRacers = data.MaxRacers
		State.RacerCount = data.RacerCount
		State.Password = data.Password
		State.UpdateRaceInfoLabel()
		LeaveRaceButton.Text = IsLocalHost() and "CANCEL RACE" or "LEAVE RACE"
		HubButton.Visible = false
		LeaveRaceButton.Visible = true
		UI.StandingsPanel.Visible = true
		print("[MX-DEBUG] [RaceClient] JOIN_SUCCESS | race:", data.RaceId, "| laps:", State.TotalLaps)
		if HubPanel.Visible then
			HubPanel.Visible = false
		end
		ShowToast("Joined race", CLR_ACCENT_GREEN, 2)
		if IsLocalHost() and data.HostType == "player" then
			OpenBikePickerForRace(data.RaceId, data.BikeClass or "open", nil)
		end

	elseif event == "JOIN_FAILED" then
		ShowToast(data.Reason or "Failed to join", CLR_ACCENT_RED, 3)

	elseif event == "WAITING_FOR_HOST" then
		State.HostUserId = data.HostPlayerId or State.HostUserId
		if State.PickerOpen then
			State._pendingWaitingForHost = true
		else
			UI.PhaseBanner.Visible = true
			UI.PhaseBannerLabel.Text = "WAITING FOR HOST"
			UI.PhaseBannerLabel.TextColor3 = Colors.CUT_WARNING
			HostBeginButton.Visible = IsLocalHost()
			if IsLocalHost() then LeaveRaceButton.Text = "CANCEL RACE" end
		end

	elseif event == "SPECTATE_STARTED" then
		if HideResults then HideResults() end
		HubButton.Visible = false
		StartSpectating(data.RaceId)

	elseif event == "GATE_SELECT_START" then
		State.HostUserId = data.HostPlayerId or State.HostUserId
		State.HostType = data.HostType or State.HostType
		HidePhaseBanner()
		HostBeginButton.Visible = false
		HostEndGateButton.Visible = IsLocalHost()
		LeaveRaceButton.Text = IsLocalHost() and "CANCEL RACE" or "LEAVE RACE"
		LeaveRaceButton.Visible = true
		ShowGateUI(data.GateCount, MXFX.unpackGateSlots(data.GateSlots), State.RaceId)

	elseif event == "COUNTDOWN_READY" then
		State.HostUserId = data.HostPlayerId or State.HostUserId
		HostEndGateButton.Visible = false
		State.HostBeginCountdownButton.Visible = IsLocalHost()

	elseif event == "RACER_COUNT_UPDATE" then
		State.RacerCount = data.RacerCount
		State.MaxRacers = data.MaxRacers or State.MaxRacers
		State.UpdateRaceInfoLabel()

	elseif event == "GATE_UPDATE" then
		UpdateGateSlots(MXFX.unpackGateSlots(data.GateSlots))

	elseif event == "GATE_SELECTED" then
		State.Gate = data.Slot
		CollapseToHintOnly()
		ShowToast("Gate #" .. data.Slot .. " selected - bike incoming", CLR_ACCENT_GREEN, 4)

	elseif event == "GATE_FAILED" then
		MXFX.gateLocked = false
		ShowToast(data.Reason or "Gate selection failed", CLR_ACCENT_RED, 2)

	elseif event == "CONTROLS_LOCKED" then
		State.Locked = true
		LeaveRaceButton.Visible = true

	elseif event == "CONTROLS_UNLOCKED" then
		State.Locked = false
		LeaveRaceButton.Text = "LEAVE RACE"
		State.RaceInfoLabel.Visible = false

	elseif event == "PLAYER_FINISHED" then
		ShowToast((data.PlayerName or "?") .. " finished " .. (data.Position or "?"), CLR_GOLD, 3)

	elseif event == "PLAYER_DNF" then
		ShowToast((data.PlayerName or "?") .. " DNF", CLR_ACCENT_RED, 3)

	elseif event == "DNF_SPECTATE" then
		if not State.RaceId then return end
		State.IsSpec = true
		State.IsRacing = false
		HideHUD()
		HubButton.Visible = false
		SpectatorHUD.Visible = true
		UpdateRetryButtonVisibility()
		ShowToast("DNF - now spectating leader", Colors.CUT_WARNING, 3)

	elseif event == "DNF_TELEPORTED" then
		State.IsRacing = false
		State.IsDNF = true
		HubButton.Visible = false
		UI.StandingsPanel.Visible = false
		HideHUD()
		ShowToast("DNF - returned to spawn", Colors.CUT_WARNING, 3)

	elseif event == "OVERFLOW_SPECTATE" then
		State.IsRacing = false
		HubButton.Visible = false
		ShowToast(data.Reason or "Moved to spectator (race full)", Colors.CUT_WARNING, 4)

	elseif event == "KICKED_FROM_RACE" then
		HubButton.Visible = false
		ResetState()
		ShowToast(data.Reason or "Removed from race", CLR_ACCENT_RED, 4)

	elseif event == "DIED_DURING_RACE" then
		State.LastRaceId = data.RaceId
		HubButton.Visible = false
		ResetState()
		ShowToast("You died — race ended", CLR_ACCENT_RED, 4)
		State.LastRaceSpectateButton.Visible = true
		task.delay(10, function()
			if State.LastRaceSpectateButton then State.LastRaceSpectateButton.Visible = false end
		end)

	elseif event == "HOST_DISCONNECTED" then
		ResetState()
		ShowToast("Host disconnected", Colors.CUT_WARNING, 4)

	elseif event == "RACE_CANCELLED" then
		if State.CloseAnnounce then State.CloseAnnounce(data.RaceId) end
		HubButton.Visible = false
		ResetState()
		HidePhaseBanner()
		ShowToast(data.Reason or "Race cancelled", Colors.CUT_WARNING, 3)

	elseif event == "RETRY_USED" then
		ShowToast(string.format("RETRY %d/%d", data.Count or 0, data.Max or 3), Colors.CUT_WARNING, 2)
		-- Bike camera views (chassis Screen gui) can hold a scriptable camera
		-- anchored at the pre-teleport spot; snap back to the default camera.
		Camera.CameraType = Enum.CameraType.Custom
		local _hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if _hum then Camera.CameraSubject = _hum end

	elseif event == "RETRY_BLOCKED" then
		ShowToast(data.Reason or "3/3 retries used", CLR_ACCENT_RED, 3)

	elseif event == "NOT_ENOUGH_RACERS" then
		ShowToast(data.Reason or "Waiting for more racers...", Colors.CUT_WARNING, 3)

	elseif event == "RACE_PAUSED" then
		ShowToast("Race paused", Colors.CUT_WARNING, 3)

	elseif event == "RACE_RESUMED" then
		ShowToast("Race resumed", CLR_ACCENT_GREEN, 2)

	elseif event == "RACE_RESTARTED" then
		ResetState()
		ShowToast("Race restarted", Colors.CUT_WARNING, 3)

	elseif event == "HOST_RACE_ENDED" then
		ShowToast(data.Reason or "Your race has ended", CLR_ACCENT_GREEN, 5)

	elseif event == "RACE_REMOVED" then
		if State.CloseAnnounce then State.CloseAnnounce(data.RaceId) end
		if State.RaceId == data.RaceId then ResetState() end

	elseif event == "RESPAWN_ROLLBACK" then
		ShowToast(string.format("Rolled back to last checkpoint - Respawn %d/%d",
			data.RespawnCount or 0, data.MaxRespawns or 0), Colors.CUT_WARNING, 4)

	elseif event == "WRONG_GATE_WARNING" then
		ShowToast(string.format("Wrong gate! Return to Gate #%d (%.0fs grace)",
			data.YourGate or 0, data.GraceSeconds or 0), Colors.CUT_WARNING, 3)

	elseif event == "WRONG_GATE_TELEPORTED" then
		ShowToast(string.format("Teleported to your gate (Gate #%d)",
			data.YourGate or 0), CLR_ACCENT_BLUE, 2)

	elseif event == "DISMOUNTED_MID_RACE" then
		ShowToast(data.Message or "Remount your bike to continue",
			Colors.CUT_WARNING, 15)

	elseif event == "CHECKPOINT_MISSED" then
		MXFX.showMissedCheckpoint()

	elseif event == "WRONG_DIRECTION" then
		ShowToast("Wrong Direction!", Colors.CUT_WARNING, 2)
	end
end)

RacePhaseUpdate.OnClientEvent:Connect(function(data)
	if data then
		State.Phase = data.Phase
		print("[MX-DEBUG] [RaceClient] Phase update:", data.Phase)
		if State.CloseAnnounce and data.RaceId and data.Phase
			and data.Phase ~= RaceConfig.PHASE.INTERMISSION
			and data.Phase ~= RaceConfig.PHASE.GATE_PICK then
			State.CloseAnnounce(data.RaceId)
		end
	end
end)

CountdownUpdate.OnClientEvent:Connect(function(data)
	if not data then return end
	if not State.RaceId or (data.RaceId and data.RaceId ~= State.RaceId) then return end
	local event = data.Event

	if State.IsSpec and (event == "PITBOARD" or event == "LIGHT" or event == "FINAL_COUNTDOWN") then
		HideCountdown()
		return
	end

	if event == "ENTRY_TIMER" then
		ShowPhaseBanner("ENTRY_TIMER", data.Remaining)

	elseif event == "GATE_SELECT_TIMER" then
		if State.HostType ~= "player" then
			if not UserInputService.TouchEnabled then
				ShowPhaseBanner("GATE_SELECT_TIMER", data.Remaining)
			end
			GateTimerLabel.Text = (data.Remaining or 0) .. "s"
			GateTimerLabel.TextColor3 = (data.Remaining and data.Remaining <= 5)
				and CLR_ACCENT_RED or CLR_TEXT_PRIMARY
		else
			GateTimerLabel.Text = "Host"
		end

	elseif event == "PITBOARD" then
		ShowPhaseBanner("PITBOARD", data.Seconds)
		if data.Seconds <= 10 then
			SetTrafficLight("RED")
			UI.LightPanel.Visible = true
			UI.CountdownOverlay.Visible = true
		end

	elseif event == "LIGHT" then
		SetTrafficLight(data.Color)
		UI.LightPanel.Visible = true
		UI.CountdownOverlay.Visible = true

	elseif event == "FINAL_COUNTDOWN" then
		HostBeginButton.Visible = false
		HostEndGateButton.Visible = false
		State.HostBeginCountdownButton.Visible = false
		HidePhaseBanner()
		ShowCountdownNumber(data.Number)
		if data.Number == 0 then
			HideGateUI()
			if not State.IsSpec then ShowHUD(State.TotalLaps) end
		end

	elseif event == "GRACE_TIMER" then
		if (data.Remaining or 0) <= 0 then HidePhaseBanner() return end
		ShowPhaseBanner("GRACE_TIMER", data.Remaining)
	end
end)

LapUpdate.OnClientEvent:Connect(function(data)
	if not data then return end

	if data.Event == "CHECKPOINT_HIT" then
		PlaySound("Checkpoint")
		if data.TotalCheckpoints and data.TotalCheckpoints > 0 and data.CheckpointIndex then
			local progress = data.CheckpointIndex / data.TotalCheckpoints
			Tween(UI.CheckpointFill, { Size = UDim2.new(progress, 0, 1, 0) }, 0.2):Play()
		end
		return
	end

	if data.Event == "FINISHED" then
		State.IsFin = true
		State.IsRacing = false
		HubButton.Visible = false
		UpdateRetryButtonVisibility()
		print("[MX-DEBUG] [RaceClient] Player FINISHED | position:", data.Position)
		ShowFlag("FINISH")
		ShowToast(
			RaceUtil.FormatPosition(data.Position) .. " - " .. (data.TotalTime or ""),
			CLR_GOLD, 5)
		return
	end

	State.TotalLaps = data.TotalLaps or State.TotalLaps
	UpdateLap(data.CurrentLap, data.TotalLaps, data.LapTime, data.BestLap)
end)

PositionUpdate.OnClientEvent:Connect(function(data)
	if not data then return end

	if data.YourPosition then UpdatePosition(data.YourPosition, data.TotalRacers or 0) end

	if data.Positions then
		UpdateStandings(data)

		if State.IsSpec and State.SpecTarget then
			local sp = Players:GetPlayerByUserId(State.SpecTarget)
			if sp then
				for _, e in ipairs(data.Positions) do
					if e.Name == sp.Name then
						State._specStat = {
							Pos = e.Position or "?", Lap = e.Lap or 0,
							BaseSec = (not e.Finished and not e.DNF) and RaceUtil.ParseTimeStr(e.TotalTime) or nil,
							TimeStr = e.TotalTime or "", At = os.clock(),
						}
						SpectatorStats.Text = "P" .. tostring(State._specStat.Pos)
							.. " | L" .. tostring(State._specStat.Lap)
							.. " | " .. State._specStat.TimeStr
						break
					end
				end
			end
		end
	end
end)

RunService.Heartbeat:Connect(function()
	if not (State.IsSpec and State.SpecTarget and State._specStat) then return end
	local _s = State._specStat
	local _t = _s.TimeStr
	if type(_s.BaseSec) == "number" then
		_t = RaceUtil.FormatTime(_s.BaseSec + (os.clock() - _s.At))
	end
	SpectatorStats.Text = "P" .. tostring(_s.Pos) .. " | L" .. tostring(_s.Lap) .. " | " .. _t
end)

PenaltyNotify.OnClientEvent:Connect(function(data)
	if data then
		print("[MX-DEBUG] [RaceClient] PenaltyNotify type:", data.Type)
		ShowPenalty(data.Type, data)
	end
end)

CutWarning.OnClientEvent:Connect(function(data)
	if data then
		print("[MX-DEBUG] [RaceClient] CutWarning | cuts:", data.CutCount, "/", data.MaxCuts)
		ShowPenalty("CUT", data)
	end
end)

DNFNotify.OnClientEvent:Connect(function(data)
	if data then
		print("[MX-DEBUG] [RaceClient] DNFNotify received | reason:", data.Reason)
		ShowDnfBanner(data.Reason)
		ShowPenalty("DNF", data)
		State.IsDNF = true
		State.IsRacing = false
		UpdateRetryButtonVisibility()
	end
end)

FalseStartNotify.OnClientEvent:Connect(function(data)
	print("[MX-DEBUG] [RaceClient] FalseStartNotify received")
	ShowPenalty("FALSE_START", data or {})
end)

LastLapNotify.OnClientEvent:Connect(function(data)
	if data then
		print("[MX-DEBUG] [RaceClient] LastLapNotify | flag:", data.FlagType)
		ShowFlag(data.FlagType)
	end
end)

GateDropped.OnClientEvent:Connect(function()
	print("[MX-DEBUG] [RaceClient] GateDropped")
	PlaySound("Gate")
	HideGateUI()
end)

PersonalBestNotify.OnClientEvent:Connect(function(data)
	if not data or not data.LapTime then return end
	print("[MX-DEBUG] [RaceClient] PersonalBestNotify | lap:", data.Lap, "| time:", data.LapTime)
	ShowPbToast(data.LapTime, data.Lap)
end)

RaceFinishedEvent.OnClientEvent:Connect(function(data)
	if not data then return end
	print("[MX-DEBUG] [RaceClient] RaceFinished received | results:", #(data.Results or {}))
	HideHUD()
	LeaveRaceButton.Visible = false
	HideCountdown()
	HideFlag()
	HidePhaseBanner()
	HideGateUI()
	if not State.IsSpec then ShowResults(data) end

	local finishedRaceId = State.RaceId
	task.delay(RaceConfig.UI.RESULTS_AUTO_CLOSE, function()
		if not UI.ResultsBoard.Visible then return end
		-- Player may have joined a different race since; leave it alone.
		if State.RaceId ~= finishedRaceId then return end
		HideResults()
		if State.RaceId then LeaveRaceEvent:FireServer() end
		ResetState()
	end)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamepassId, wasPurchased)
	if player == LocalPlayer
		and gamepassId == RaceConfig.HOST_GAMEPASS_ID
		and wasPurchased then

		State.HasHost = true
		ShowToast("Host Gamepass unlocked", CLR_ACCENT_GREEN, 5)
		if State.HubOpen and State.Tab == "HOST" then BuildHostPanel() end

		local GamepassPurchasedEvent = Remotes:FindFirstChild("GamepassPurchased")
		if GamepassPurchasedEvent then GamepassPurchasedEvent:FireServer() end
	end
end)

ResetState()
HidePhaseBanner()

HubPanel.Visible = false
HUD.Visible = false
GatePanel.Visible = false
UI.CountdownOverlay.Visible = false
UI.ResultsBoard.Visible = false
SpectatorHUD.Visible = false
PasswordPrompt.Visible = false
SpectatorDropdown.Visible = false
UI.DnfBanner.Visible = false
UI.PbToast.Visible = false
RetryButton.Visible = false

print(string.format(
	"[RaceClient] v2.5 initialized | Player: %s | %s",
	LocalPlayer.Name, os.date("%Y-%m-%d %H:%M:%S")))

;(function()
	local RaceAnnounce      = Remotes:WaitForChild("RaceAnnounce")
	local RaceAnnounceClose = Remotes:WaitForChild("RaceAnnounceClose")
	local AnnouncePopups = {}
	local AnnounceBars   = {}

	local isMobile = UserInputService.TouchEnabled
	local EDGE = 16

	local AnnounceContainer = Instance.new("Frame")
	AnnounceContainer.Name = "RaceAnnounceContainer"
	AnnounceContainer.Size = UDim2.new(0, 240, 0, 0)
	AnnounceContainer.AutomaticSize = Enum.AutomaticSize.Y
	AnnounceContainer.BackgroundTransparency = 1
	AnnounceContainer.ZIndex = 60
	if isMobile then
		AnnounceContainer.AnchorPoint = Vector2.new(1, 0)
		AnnounceContainer.Position = UDim2.new(1, -EDGE, 0, EDGE)
	else
		AnnounceContainer.AnchorPoint = Vector2.new(1, 1)
		-- Above the bike speedometer — the bottom-right corner belongs to the
		-- chassis gauge, cards were rendering underneath it.
		AnnounceContainer.Position = UDim2.new(1, -EDGE, 1, -240)
	end
	AnnounceContainer.Parent = ScreenGui

	local _layout = Instance.new("UIListLayout")
	_layout.FillDirection = Enum.FillDirection.Vertical
	_layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	_layout.VerticalAlignment = isMobile and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
	_layout.SortOrder = Enum.SortOrder.LayoutOrder
	_layout.Padding = UDim.new(0, 8)
	_layout.Parent = AnnounceContainer

	local function CloseAnnounce(raceId)
		if not raceId then return end
		local tw = AnnounceBars[raceId]
		if tw then tw:Cancel(); AnnounceBars[raceId] = nil end
		local card = AnnouncePopups[raceId]
		if card then
			AnnouncePopups[raceId] = nil
			if card.Parent then card:Destroy() end
		end
	end

	local function ShowAnnounce(info)
		if not info or not info.RaceId then return end
		if info.HasPassword then return end
		if info.Phase and info.Phase ~= RaceConfig.PHASE.INTERMISSION
			and info.Phase ~= RaceConfig.PHASE.GATE_PICK then return end
		if State.RaceId ~= nil then return end
		local existing = AnnouncePopups[info.RaceId]
		if existing then
			local cl = existing:FindFirstChild("CountLabel")
			if cl and info.RacerCount and info.MaxRacers then
				cl.Text = string.format("%d / %d racers", info.RacerCount, info.MaxRacers)
			end
			return
		end

		-- Max 2 cards on screen: drop the oldest to make room.
		local order = {}
		for id, c in pairs(AnnouncePopups) do
			order[#order + 1] = { id = id, t = c:GetAttribute("MX_AnnounceT") or 0 }
		end
		if #order >= 2 then
			table.sort(order, function(a, b) return a.t < b.t end)
			for i = 1, #order - 1 do CloseAnnounce(order[i].id) end
		end

		local raceId  = info.RaceId
		local bikeCls = info.BikeClass or "open"
		local hostTxt = (info.HostType == "server") and "Server race"
			or (tostring(info.Host or "Player") .. "'s race")

		local card = MakeFrame({
			Name = "AnnounceCard", Size = UDim2.new(1, 0, 0, 100),
			Bg = CLR_BG_SECONDARY, Cr = 10, Parent = AnnounceContainer,
		})
		card.ZIndex = 60
		card:SetAttribute("MX_AnnounceT", os.clock())
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12); pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 10); pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = card

		local title = Instance.new("TextLabel")
		title.Name = "Title"; title.BackgroundTransparency = 1
		title.Position = UDim2.new(0, 0, 0, 0); title.Size = UDim2.new(1, -24, 0, 20)
		title.Font = Enum.Font.GothamBold; title.TextSize = 15
		title.TextColor3 = CLR_TEXT_PRIMARY; title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.Text = tostring(info.TrackName or "Race")
		title.ZIndex = 61; title.Parent = card

		local sub = Instance.new("TextLabel")
		sub.Name = "Sub"; sub.BackgroundTransparency = 1
		sub.Position = UDim2.new(0, 0, 0, 22); sub.Size = UDim2.new(1, 0, 0, 14)
		sub.Font = Enum.Font.Gotham; sub.TextSize = 12
		sub.TextColor3 = CLR_TEXT_MUTED; sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = hostTxt; sub.ZIndex = 61; sub.Parent = card

		local cnt = Instance.new("TextLabel")
		cnt.Name = "CountLabel"; cnt.BackgroundTransparency = 1
		cnt.Position = UDim2.new(0, 0, 0, 37); cnt.Size = UDim2.new(1, 0, 0, 14)
		cnt.Font = Enum.Font.Gotham; cnt.TextSize = 12
		cnt.TextColor3 = CLR_TEXT_MUTED; cnt.TextXAlignment = Enum.TextXAlignment.Left
		cnt.Text = string.format("%d / %d racers", info.RacerCount or 1, info.MaxRacers or 0)
		cnt.ZIndex = 61; cnt.Parent = card

		local joinBtn = MakeButton({
			Name = "JoinBtn", Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 0, 1, -27), Bg = CLR_ACCENT_GREEN,
			Text = "JOIN RACE", TC = CLR_TEXT_PRIMARY, Cr = 6, Parent = card,
		})
		joinBtn.TextScaled = false; joinBtn.TextSize = 13; joinBtn.ZIndex = 61

		local bar = Instance.new("Frame")
		bar.Name = "ProgressBar"; bar.BorderSizePixel = 0
		bar.BackgroundColor3 = CLR_TEXT_MUTED
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.new(0, 0, 1, 0)
		bar.Size = UDim2.new(1, 0, 0, 3)
		bar.ZIndex = 62; bar.Parent = card
		local barTween = Tween(bar, { Size = UDim2.new(0, 0, 0, 3) }, 20, Enum.EasingStyle.Linear)
		barTween:Play()
		AnnounceBars[raceId] = barTween

		local closeBtn = MakeButton({
			Name = "CloseBtn", Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(1, -20, 0, 0), Bg = CLR_BG_TERTIARY,
			Text = "X", TC = CLR_TEXT_PRIMARY, Cr = 6, Parent = card,
		})
		closeBtn.TextScaled = false; closeBtn.TextSize = 12; closeBtn.ZIndex = 61

		AnnouncePopups[raceId] = card

		task.delay(20, function()
			if AnnouncePopups[raceId] == card then
				CloseAnnounce(raceId)
			end
		end)

		joinBtn.MouseButton1Click:Connect(function()
			CloseAnnounce(raceId)
			OpenBikePickerForRace(raceId, bikeCls, nil)
		end)
		closeBtn.MouseButton1Click:Connect(function()
			CloseAnnounce(raceId)
		end)
	end

	State.ShowAnnounce  = ShowAnnounce
	State.CloseAnnounce = CloseAnnounce

	RaceAnnounce.OnClientEvent:Connect(function(info)
		if ShowAnnounce then ShowAnnounce(info) end
	end)
	RaceAnnounceClose.OnClientEvent:Connect(function(data)
		if CloseAnnounce and data then CloseAnnounce(data.RaceId) end
	end)
end)()