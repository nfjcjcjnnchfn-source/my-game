local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local UpgradeMenu = {};
UpgradeMenu.Conncetions = {};

local ClickSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer.PlayerGui

local function HideAllInFrame(UpgradeInfo)
	for _, itm in UpgradeInfo.Detail:GetChildren() do
		if itm:IsA("ImageLabel") or itm:IsA("TextLabel") or itm:IsA("ImageButton") then
			itm.Visible = false
		end
	end
end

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

function UpgradeMenu:Init()
	local MainGui = PlayerGui:WaitForChild("Main_Gui")
	local UpgradeFrame = MainGui:WaitForChild("UpgradeMenu_Frame")
	local UpgradeInfo = MainGui:WaitForChild("UpgradeInfo_Frame")
	local CloseBtn = UpgradeFrame:WaitForChild("Close")
	local Page01 = UpgradeFrame:WaitForChild("Page01")
	local Page02 = UpgradeFrame:WaitForChild("Page02")
	local Page03 = UpgradeFrame:WaitForChild("Page03")
	local Page04 = UpgradeFrame:WaitForChild("Page04")
	local closeconn
	local page01conn
	local page02conn
	local page03conn
	local page04conn
	closeconn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		SetDefaults()
	end)
	page01conn = Page01.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		HideOther(UpgradeInfo.TitleList, "Page01")
		HideOther(UpgradeInfo.PageList, "Page01")
		HideAllInFrame(UpgradeInfo)
		UpgradeInfo.Visible = true
	end)
	page02conn = Page02.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		HideOther(UpgradeInfo.TitleList, "Page02")
		HideOther(UpgradeInfo.PageList, "Page02")
		HideAllInFrame(UpgradeInfo)
		UpgradeInfo.Visible = true
	end)
	page03conn = Page03.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		HideOther(UpgradeInfo.TitleList, "Page03")
		HideOther(UpgradeInfo.PageList, "Page03")
		HideAllInFrame(UpgradeInfo)
		UpgradeInfo.Visible = true
	end)
	page04conn = Page04.Activated:Connect(function()
		ClickSound:Play()
		UpgradeFrame.Visible = false
		HideOther(UpgradeInfo.TitleList, "Page04")
		HideOther(UpgradeInfo.PageList, "Page04")
		HideAllInFrame(UpgradeInfo)
		UpgradeInfo.Visible = true
	end)
	
	UpgradeFrame.Visible = false
	
	table.insert(UpgradeMenu.Conncetions, closeconn)
	table.insert(UpgradeMenu.Conncetions, page01conn)
	table.insert(UpgradeMenu.Conncetions, page02conn)
	table.insert(UpgradeMenu.Conncetions, page03conn)
	table.insert(UpgradeMenu.Conncetions, page04conn)
end

function UpgradeMenu:Stop()
	for _, conn in UpgradeMenu.Conncetions do
		conn:Disconnect()
		conn = nil
	end
end

return UpgradeMenu;