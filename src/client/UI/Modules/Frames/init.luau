local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local Frames = {};
Frames.Default = {
	"Bloodline_Frame",
	"Setting_Frame",
	"Shop_Frame",
	"Stats_Frame",
	"TeleportSell_Frame",
	"UpgradeInfo_Frame",
	"UpgradeMenu_Frame",
	"AutoclickerTutor_Frame",
	"Event_Frame",
	"Reborn_Frame",
	"PlayerHunter_Frame",
	"RebornShop_Frame",
	"SuperRebirth_Frame",
	"Boost_Frame"
};
Frames.Conns = {};

local moduledata = require(game:GetService("ReplicatedStorage").Shared.Client.LocalData)
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")
local ClickSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound")
local RebornsEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Reborns")
local BackEvent = RebornsEvent:WaitForChild("Back")

if not moduledata.IsLoaded then
	repeat task.wait(.1) until moduledata.IsLoaded == true
end

function Frames:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local TeleportSellFrame = MainGui:WaitForChild("TeleportSell_Frame")
	local Detail = TeleportSellFrame:WaitForChild("Detail")
	local GoBtn = Detail:WaitForChild("GoButton")
	local UpgradeBtn = Detail:WaitForChild("UpgradeButton")
	local GpFrame = TeleportSellFrame:WaitForChild("GamePass")
	local BuyBtn = GpFrame:WaitForChild("BuyButton")
	local CloseBtn  = TeleportSellFrame:WaitForChild("Close")
	
	if moduledata.Data.Gamepasses["InfiniteSize"] then
		GpFrame.Visible = false
	else
		GpFrame.Visible = true
	end
	
	GoBtn.Activated:Connect(function()
		ClickSound:Play()
		local Char = LocalPlayer.Character
		local Sell = workspace:WaitForChild("SellShop"):WaitForChild("Mark01")
		local HipH = Char:WaitForChild("Humanoid").HipHeight
		if Char:WaitForChild("Humanoid").Health < 0 then
			return
		end
		Char:PivotTo(CFrame.new() + Sell.Position + Vector3.new(0, HipH, 0))
		TeleportSellFrame.Visible = false
	end)
	
	UpgradeBtn.Activated:Connect(function()
		ClickSound:Play()
		local Char = LocalPlayer.Character
		local Sell = workspace:WaitForChild("SellShop"):WaitForChild("Mark02")
		local HipH = Char:WaitForChild("Humanoid").HipHeight
		if Char:WaitForChild("Humanoid").Health < 0 then
			return
		end
		Char:PivotTo(CFrame.new() + Sell.Position + Vector3.new(0, HipH, 0))
		TeleportSellFrame.Visible = false
	end)
	
	BuyBtn.Activated:Connect(function()
		ClickSound:Play()
		Remote:FireServer("PurchaseGamepass", "InfiniteSize")
	end)
	
	CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		TeleportSellFrame.Visible = false
	end)
	
	TeleportSellFrame.Visible = false
	
	for _, mdl in script:GetChildren() do
		task.spawn(function()
			local succ, res = pcall(function()
				return require(mdl):Init()
			end)
			if not succ then
				warn("[" .. mdl.Name .. "]: " .. res)
			end
		end)
	end
	
	local cnn
	cnn = BackEvent.OnClientEvent:Connect(function()
		local upgrade_info_module = require(script:WaitForChild("UpgradeInfo"))
		upgrade_info_module:Stop()
		upgrade_info_module:Init()
	end)
	
	table.insert(Frames.Conns, cnn)
end

function Frames:HideAll(white_list : any)
	local PassTable = {};
	if type(white_list) == "string" then
		PassTable = {white_list}
	elseif type(white_list) == "table" then
		PassTable = white_list
	end
	for _, Frame in LocalPlayer.PlayerGui:WaitForChild("Main_Gui"):GetChildren() do
		if table.find(Frames.Default, Frame.Name) and not table.find(PassTable, Frame.Name) then
			Frame.Visible = false
		end
	end
end

function Frames:Stop()
	for _, mdl in script:GetChildren() do
		local succ, res = pcall(function()
			return require(mdl):Stop()
		end)
		if not succ then
			warn("[" .. mdl.Name .. "]: " .. res)
		end
	end
	for _, conn in Frames.Conns do
		conn:Disconnect()
	end
	Frames.Conns = {};
end

return Frames;