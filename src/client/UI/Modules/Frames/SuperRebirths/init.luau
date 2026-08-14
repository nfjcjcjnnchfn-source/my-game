local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Remotes = ReplicatedStorage:WaitForChild("Events")
local SuperRebirthEvents = Remotes:WaitForChild("SuperRebirths")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local LocalPlayer = Players.LocalPlayer
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local ErrorSound = LocalSoundStorage:WaitForChild("Error_Sound")
local PurchaseSound = LocalSoundStorage:WaitForChild("BuyItemSuccess_Sound")
local StageSound = LocalSoundStorage:WaitForChild("Stage")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local PlayEffect = require(script:WaitForChild("PlayEffect"))
local LocalData = require(Client.LocalData)

local SuperRebirths = {}
SuperRebirths.Connections = {}

if not LocalData.IsLoaded then
	repeat
		task.wait(.1)
	until LocalData.IsLoaded
end

local function GetSuperRebirthData(SRId: number)
	if ClientDataStorage.SuperRebirths[SRId] then
		return ClientDataStorage.SuperRebirths[SRId]
	else
		return "MAX"
	end
end

function SuperRebirths:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local SRGui = MainGui:WaitForChild("SuperRebirth_Frame")
	local CoreSRGui = SRGui:WaitForChild("Bg_Image")
	local CloseBtn = SRGui:WaitForChild("CloseBtn")
	local SRActivateBtn = SRGui:WaitForChild("Reborn_ImgBtn")
	local CurrentSR = LocalData.Data.Stats.SuperRebirths or 0
	local CurrentSRData = GetSuperRebirthData(CurrentSR)
	local NextSRData = GetSuperRebirthData(CurrentSR + 1)
	
	local close_conn
	local sr_conn
	
	local function UpdateVisual()
		CurrentSR = LocalData.Data.Stats.SuperRebirths or 0
		CurrentSRData = GetSuperRebirthData(CurrentSR)
		NextSRData = GetSuperRebirthData(CurrentSR + 1)
		if NextSRData ~= "MAX" then
			CoreSRGui:WaitForChild("Txt_1").Text = CurrentSR + 1 .. (CurrentSR+1==1 and "st" or CurrentSR+1==2 and "nd" or CurrentSR+1==3 and "rd" or "th") .. " Super Rebirth Requirements:"
			CoreSRGui:WaitForChild("Coin_Txt").Text = ClientDataStorage.AddComas(NextSRData.Price) .. " Coins"
			CoreSRGui:WaitForChild("Rebirth_Txt").Text = NextSRData.Stage .. (NextSRData.Stage == 1 and "st" or NextSRData.Stage == 2 and "nd" or NextSRData.Stage == 3 and "rd" or "th") .. " Stage"
			CoreSRGui:WaitForChild("boost_Txt").Text = string.format(
				'<font color="#FFD700">Boosts:</font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin ' ..
					'<font color="#FF3333">></font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin',
				CurrentSRData.MuscleBoost, CurrentSRData.CoinBoost,
				NextSRData.MuscleBoost, NextSRData.CoinBoost
			)
		else
			CoreSRGui:WaitForChild("Txt_1").Text = CurrentSR + 1 .. (CurrentSR+1==1 and "st" or CurrentSR+1==2 and "nd" or CurrentSR+1==3 and "rd" or "th") .. " Super Rebirth Requirements:"
			CoreSRGui:WaitForChild("Coin_Txt").Text = "MAX SUPER REBIRTH"
			CoreSRGui:WaitForChild("Rebirth_Txt").Text = "MAX SUPER REBIRTH"
			CoreSRGui:WaitForChild("boost_Txt").Text = string.format(
				'<font color="#FFD700">Boosts:</font> ' ..
					'<font color="#FFD700">X%d</font> Muscle <font color="#FFD700">X%d</font> Coin ',
				CurrentSRData.MuscleBoost, CurrentSRData.CoinBoost
			)
		end
	end
	
	close_conn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		SRGui.Visible = false
	end)
	
	sr_conn = SRActivateBtn.Activated:Connect(function()
		ClickSound:Play()
		local OldSRCount = LocalData.Data.Stats.SuperRebirths or 0
		local purchase_result = SuperRebirthEvents:FindFirstChild("_"):InvokeServer()
		if purchase_result then
			SRGui.Visible = false
			PurchaseSound:Play()
			StageSound:Play()
			PlayEffect()
			local attempts = 0
			repeat
				task.wait(.05)
				attempts += 1
			until (LocalData.Data.Stats.SuperRebirths or 0) ~= OldSRCount or attempts >= 20
			UpdateVisual()
			task.wait(10)
			SRGui.Visible = true
		else
			ErrorSound:Play()
		end
	end)
	
	UpdateVisual()
	
	table.insert(SuperRebirths.Connections, close_conn)
	table.insert(SuperRebirths.Connections, sr_conn)
end

function SuperRebirths:Stop()
	for _, conn in SuperRebirths.Connections do
		conn:Disconnect()
	end
	SuperRebirths.Connections = {}
end

return SuperRebirths