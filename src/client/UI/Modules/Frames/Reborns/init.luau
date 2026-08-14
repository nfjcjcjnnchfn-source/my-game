local ReplicatedStorage = game:GetService("ReplicatedStorage");
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Remotes = ReplicatedStorage:WaitForChild("Events")
local RebornEvents = Remotes:WaitForChild("Reborns")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local LocalPlayer = Players.LocalPlayer
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local ErrorSound = LocalSoundStorage:WaitForChild("Error_Sound")
local PurchaseSound = LocalSoundStorage:WaitForChild("BuyItemSuccess_Sound")
local StageSound = LocalSoundStorage:WaitForChild("Stage")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local PlayEffect = require(script:WaitForChild("PlayEffect"))
local LocalData = require(Client.LocalData);

local Reborns = {};
Reborns.Connections = {};

if not LocalData.IsLoaded then
	repeat
		task.wait(.1)
	until LocalData.IsLoaded
end

local function GetRebornData(RebornId: number)
	if ClientDataStorage.Reborns[RebornId] then
		return ClientDataStorage.Reborns[RebornId]
	else
		return "MAX"
	end
end

function Reborns:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local RebornsGui = MainGui:WaitForChild("Reborn_Frame")
	local CoreRebornGui = RebornsGui:WaitForChild("Bg_Image")
	local CloseBtn = RebornsGui:WaitForChild("CloseBtn")
	local RebornActivateBtn = RebornsGui:WaitForChild("Reborn_ImgBtn")
	local RebornShopOpen = RebornsGui:WaitForChild("ShopOpen")
	local RebornShopFrame = MainGui:WaitForChild("RebornShop_Frame")
	local CurrentReborn = LocalData.Data.Stats.Reborns
	local CurrentRebornData = GetRebornData(CurrentReborn)
	local NextRebornData = GetRebornData(CurrentReborn + 1)
	
	local close_conn
	local rbrn_conn
	
	local function UpdateVisual()
		CurrentReborn = LocalData.Data.Stats.Reborns
		CurrentRebornData = GetRebornData(CurrentReborn)
		NextRebornData = GetRebornData(CurrentReborn + 1)
		if NextRebornData ~= "MAX" then
			CoreRebornGui:WaitForChild("Txt_1").Text = CurrentReborn + 1 .. (CurrentReborn+1==1 and "st" or CurrentReborn+1==2 and "nd" or CurrentReborn+1==3 and "rd" or "th") .. " Reborn Requirements:"
			CoreRebornGui:WaitForChild("Coin_Txt").Text = ClientDataStorage.AddComas(NextRebornData.Price) .. " Coins"
			CoreRebornGui:WaitForChild("Rebirth_Txt").Text = NextRebornData.Stage .. (NextRebornData.Stage == 1 and "st" or NextRebornData.Stage == 2 and "nd" or NextRebornData.Stage == 3 and "rd" or "th") .. " Stage"
			CoreRebornGui:WaitForChild("boost_Txt").Text = string.format(
				'<font color="#00BFFF">Boosts:</font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin ' ..
					'<font color="#FF3333">></font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin',
				CurrentRebornData.MuscleBoost, CurrentRebornData.CoinBoost,
				NextRebornData.MuscleBoost, NextRebornData.CoinBoost
			)
		else
			CoreRebornGui:WaitForChild("Txt_1").Text = CurrentReborn + 1 .. (CurrentReborn+1==1 and "st" or CurrentReborn+1==2 and "nd" or CurrentReborn+1==3 and "rd" or "th") .. " Reborn Requirements:"
			CoreRebornGui:WaitForChild("Coin_Txt").Text = "MAX REBORN"
			CoreRebornGui:WaitForChild("Rebirth_Txt").Text = "MAX REBORN"
			CoreRebornGui:WaitForChild("boost_Txt").Text = string.format(
				'<font color="#00BFFF">Boosts:</font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin ',
				CurrentRebornData.MuscleBoost, CurrentRebornData.CoinBoost
			)
		end
	end
	
	close_conn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		RebornsGui.Visible = false
	end)
	
	rbrn_conn = RebornActivateBtn.Activated:Connect(function()
		ClickSound:Play()
		local OldRebornCount = LocalData.Data.Stats.Reborns
		local purchase_result = RebornEvents:FindFirstChild("_"):InvokeServer()
		if purchase_result then
			RebornsGui.Visible = false
			PurchaseSound:Play()
			StageSound:Play()
			PlayEffect()
			local attempts = 0
			repeat
				task.wait(.05)
				attempts += 1
			until LocalData.Data.Stats.Reborns ~= OldRebornCount or attempts >= 20
			UpdateVisual()
			task.wait(10)
			RebornsGui.Visible = true
		else
			ErrorSound:Play()
		end
	end)
		
	local shop_reborn_open = RebornShopOpen.Activated:Connect(function()
		ClickSound:Play()
		RebornsGui.Visible = false
		RebornShopFrame.Visible = true
	end)
	
	UpdateVisual()
	
	table.insert(Reborns.Connections, close_conn)
	table.insert(Reborns.Connections, rbrn_conn)
	table.insert(Reborns.Connections, shop_reborn_open)
end

function Reborns:Stop()
	for _, conn in Reborns.Connections do
		conn:Disconnect()
	end
	Reborns.Connections = {}
end

return Reborns;