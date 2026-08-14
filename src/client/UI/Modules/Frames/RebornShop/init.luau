local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local RebornShop = {};
RebornShop.Conns = {};

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local PurchaseSound = LocalSoundStorage:WaitForChild("BuyItemSuccess_Sound")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Reborns = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Reborns")

local LocalPlayer = Players.LocalPlayer

local LoadMainContainerFunc = require(script:WaitForChild("LoadMainContainer"))
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local LocalData = require(Client:WaitForChild("LocalData"))
local SellectedItem = require(script:WaitForChild("SellcetedItem"))

local BackEvent = Reborns:WaitForChild("Back")
local ShopEvent = Reborns:WaitForChild("Shop")

function RebornShop:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local RebornShopGui = MainGui:WaitForChild("RebornShop_Frame")
	local CloseBtn = RebornShopGui:WaitForChild("CloseBtn")
	local InfoFrame = RebornShopGui:WaitForChild("Info")
	local MainContainer = RebornShopGui:WaitForChild("Bg_Image")
	
	local close_cnn
	close_cnn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		RebornShopGui.Visible = false
	end)
	
	LoadMainContainerFunc(MainContainer:FindFirstChild("ScrollingFrame"))
	MainContainer:FindFirstChild("Points").Text = "Points: " .. ClientDataStorageMdl.AddComas(LocalData.Data.Stats.RebornPoints)
	
	local remote_cnn
	remote_cnn = BackEvent.OnClientEvent:Connect(function()
		MainContainer:FindFirstChild("Points").Text = "Points: " .. ClientDataStorageMdl.AddComas(LocalData.Data.Stats.RebornPoints)
	end)
	
	local buy_btn_conn
	buy_btn_conn = InfoFrame:FindFirstChild("BuyButton").Activated:Connect(function()
		ClickSound:Play()
		if not SellectedItem.Itm then
			return
		end
		local Result = ShopEvent:InvokeServer(SellectedItem.Itm)
		if Result then
			PurchaseSound:Play()
			task.wait(.1)
			LoadMainContainerFunc(MainContainer:FindFirstChild("ScrollingFrame"))
			MainContainer:FindFirstChild("Points").Text = "Points: " .. ClientDataStorageMdl.AddComas(LocalData.Data.Stats.RebornPoints)
		end
	end)
	
	table.insert(RebornShop.Conns, close_cnn)
	table.insert(RebornShop.Conns, remote_cnn)
end

function RebornShop:Stop()
	for _, conn in RebornShop.Conns do
		conn:Disconnect()
	end
	RebornShop.Conns = {};
end

return RebornShop;