local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local UpgradeMenu = {};
UpgradeMenu.Conncetions = {};

local ClickSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer.PlayerGui

local UpgradeInfoModule = require(script.Parent:WaitForChild("UpgradeInfo"))

local function HideOther(par, PageName)
	for _, pg in par:GetChildren() do
		if pg.Name == PageName then
			pg.Visible = true
		else
			pg.Visible = false
		end
	end
end

local function SetDefaults()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
	Lighting.Blur.Enabled = false
end

local function ClearSelection()
	if type(UpgradeInfoModule.ClearSelection) == "function" then
		pcall(UpgradeInfoModule.ClearSelection)
	end
end

local function OpenPage(UpgradeFrame, UpgradeInfo, PageName)
	UpgradeFrame.Visible = false
	HideOther(UpgradeInfo.TitleList, PageName)
	HideOther(UpgradeInfo.PageList, PageName)
	if type(UpgradeInfoModule.OpenPage) == "function" then
		pcall(UpgradeInfoModule.OpenPage, PageName)
	end
	UpgradeInfo.Visible = true
end

function UpgradeMenu:Init()
	local MainGui = PlayerGui:WaitForChild("Main_Gui")
	local UpgradeFrame = MainGui:WaitForChild("UpgradeMenu_Frame")
	local UpgradeInfo = MainGui:WaitForChild("UpgradeInfo_Frame")
	local CloseBtn = UpgradeFrame:WaitForChild("Close")
	local Pages = {
		["Page01"] = UpgradeFrame:WaitForChild("Page01"),
		["Page02"] = UpgradeFrame:WaitForChild("Page02"),
		["Page03"] = UpgradeFrame:WaitForChild("Page03"),
		["Page04"] = UpgradeFrame:WaitForChild("Page04"),
	}

	local closeconn
	closeconn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		UpgradeInfo.Visible = false
		ClearSelection()
		SetDefaults()
	end)
	table.insert(UpgradeMenu.Conncetions, closeconn)

	for PageName, PageBtn in Pages do
		local pageconn
		pageconn = PageBtn.Activated:Connect(function()
			ClickSound:Play()
			OpenPage(UpgradeFrame, UpgradeInfo, PageName)
		end)
		table.insert(UpgradeMenu.Conncetions, pageconn)
	end

	local function CheckClosed()
		task.defer(function()
			if not UpgradeFrame.Parent or not UpgradeInfo.Parent then
				return
			end
			if not UpgradeFrame.Visible and not UpgradeInfo.Visible then
				ClearSelection()
			end
		end)
	end

	local menuvisconn = UpgradeFrame:GetPropertyChangedSignal("Visible"):Connect(CheckClosed)
	local infovisconn = UpgradeInfo:GetPropertyChangedSignal("Visible"):Connect(CheckClosed)
	table.insert(UpgradeMenu.Conncetions, menuvisconn)
	table.insert(UpgradeMenu.Conncetions, infovisconn)

	UpgradeFrame.Visible = false
end

function UpgradeMenu:Stop()
	for _, conn in UpgradeMenu.Conncetions do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	UpgradeMenu.Conncetions = {};
end

return UpgradeMenu;