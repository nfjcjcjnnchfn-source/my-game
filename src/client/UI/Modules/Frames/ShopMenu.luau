local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local ShopMenuHanlder = {};
ShopMenuHanlder.Connections = {};
ShopMenuHanlder.GpConns = {};
ShopMenuHanlder.BoostConns = {};
ShopMenuHanlder.CoinsConns = {};
ShopMenuHanlder.CurrentShopState = "Robux"

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Client = Shared:WaitForChild("Client")
local Public = Shared:WaitForChild("Public")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local GpPurchaseSound = LocalSoundStorage:WaitForChild("GamePassSuccess_Sound")
local Events = ReplicatedStorage:WaitForChild("Events")
local MarketplaceEvents = Events:WaitForChild("Marketplace")
local F2PEvents = Events:WaitForChild("F2P")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage_Module = require(ClientModuleStorage.ClientDataStorage_Module)
local Transformations = require(Public:WaitForChild("Transformations"))
local BoostsInfo = require(Public:WaitForChild("BoostsInfo"))

local LocalPlayer = Players.LocalPlayer

if not LocalData.IsLoaded then
	repeat
		task.wait(.1)
	until LocalData.IsLoaded
end

function ShopMenuHanlder.UpdateAllCoins()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local ShopGui = MainGui:WaitForChild("Shop_Frame")
	local ShopPageList = ShopGui:WaitForChild("PageList")
	local ShopPage = ShopPageList:WaitForChild("Shop")
	local CoinsPage = ShopPageList:WaitForChild("Coin")
	for _, conn in ShopMenuHanlder.CoinsConns do
		conn:Disconnect()
		conn = nil
	end
	for _, coin in CoinsPage:GetChildren() do
		if not coin:IsA("ImageButton") then
			continue
		end
		local IsCoin = ClientDataStorage_Module.DevProductId[coin.Name]
		if IsCoin and string.find(coin.Name, "Coin0") then
			local CoinPackId = tonumber(coin.Name:sub(#coin.Name, #coin.Name))
			local Gives = ClientDataStorage_Module.TimeMultiplier[CoinPackId]
			local CurrentPlrStage = LocalData.Data.Equipments.CurrentStage
			local CurrentItem = LocalData.Data.Equipments.CurrentItem
			local ItemData = ClientDataStorage_Module.Income_Item[CurrentItem]
			local StageData = ClientDataStorage_Module.Stage_Item[CurrentPlrStage+1]
			local RebornData = ClientDataStorage_Module.Reborns[LocalData.Data.Stats.Reborns]
			local time_mult = Gives
			time_mult *= 6
			time_mult *= ItemData.MuscleGain
			time_mult *= StageData.Multiplier
			time_mult *= RebornData.CoinBoost
			if LocalData.Data.Gamepasses["DoubleCoin"] then
				time_mult *= 2
			end
			coin:FindFirstChild("tlName").Text = (time_mult >= 1e5 and "+" .. ClientDataStorage_Module.AddComas(time_mult) or "+" .. tostring(time_mult))
			local new_conn
			new_conn = coin.Activated:Connect(function()
				ClickSound:Play()
				MarketplaceEvents:WaitForChild("Coin?"):FireServer(coin.Name)
			end)
			table.insert(ShopMenuHanlder.CoinsConns, new_conn)
		end
	end
end

function ShopMenuHanlder:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local ShopGui = MainGui:WaitForChild("Shop_Frame")
	local ShopPageList = ShopGui:WaitForChild("PageList")
	local ShopPage = ShopPageList:WaitForChild("Shop")
	local CoinsPage = ShopPageList:WaitForChild("Coin")
	local BoostsPage = ShopPageList:WaitForChild("Boosts")
	local Close = ShopGui:WaitForChild("Close")
	local SwitchToCoins = ShopGui:WaitForChild("Coin")
	local SwitchToGamepasses = ShopGui:WaitForChild("Shop")
	local SwitchToBoosts = ShopGui:WaitForChild("Boosts")
	local ShopTitle = ShopGui:WaitForChild("Title")
	local GoldCorner = ShopGui:WaitForChild("Gold")
	local SwitchCorner = ShopGui:WaitForChild("Switch")

	local function UpdateShopTitle()
		ShopTitle.Text = ShopMenuHanlder.CurrentShopState == "Robux" and "Robux Shop" or "F2P Shop"
	end

	local function UpdateGoldVisual(gold: number)
		local formated_gold = ClientDataStorage_Module.AddComas(gold)
		if GoldCorner and GoldCorner:FindFirstChild("Corner") and GoldCorner:FindFirstChild("Corner"):FindFirstChild("TextLabel") then
			GoldCorner:FindFirstChild("Corner"):FindFirstChild("TextLabel").Text = string.format("%s (1/Min)", tostring(formated_gold))
		end
	end

	local function UpdateSwitchButtonVisual()
		SwitchCorner:WaitForChild("Btn"):WaitForChild("TextLabel").Text = ShopMenuHanlder.CurrentShopState == "Robux" and "Switch To Gold" or "Switch To Robux"
	end

	local function SwitchGoldKrutoiSly()
		CoinsPage.Visible = false
		ShopGui.Coin.Visible = false
		ShopPage.Visible = true
	end

	local function SwitchGoldObratnoSly()
		ShopGui.Coin.Visible = true
	end

	local function CloseAllPages()
		for _, page in ShopPageList:GetChildren() do
			if not page:IsA("ScrollingFrame") then
				continue
			end
			page.Visible = false
		end
	end

	local function UpdateAllPasses()
		for _, conn in ShopMenuHanlder.GpConns do
			conn:Disconnect()
			conn = nil
		end
		for _, gp in ShopPage:GetChildren() do
			if not gp:IsA("ImageButton") then
				continue
			end
			local IsGamepass = ClientDataStorage_Module.GamePass[gp.Name]
			if IsGamepass and gp.Visible == true then
				local Owns = LocalData.Data.Gamepasses[gp.Name] or false

				if gp:FindFirstChild("Owned") then
					gp.Owned.Visible = Owns
				end
				if gp:FindFirstChild("tlPrice") then
					gp.tlPrice.Visible = ShopMenuHanlder.CurrentShopState == "Robux"
				end
				if gp:FindFirstChild("gPrice") then
					gp.gPrice.Visible = ShopMenuHanlder.CurrentShopState == "F2P"
					gp.gPrice.Text = IsGamepass.GoldPrice and ClientDataStorage_Module.AddComas(IsGamepass.GoldPrice) .. " G" or ""
				end

				if not Owns then
					local NewConn = gp.Activated:Connect(function()
						ClickSound:Play()

						if ShopMenuHanlder.CurrentShopState == "Robux" then
							MarketplaceEvents:WaitForChild("NativePurchase"):FireServer(gp.Name)
							return
						end

						local price = IsGamepass.GoldPrice
						if not price then
							return
						end

						if (LocalData.Data.Stats.Gold or 0) < price then
							LocalSoundStorage:WaitForChild("Error_Sound"):Play()
							return
						end

						LocalData.Data.Gamepasses[gp.Name] = true
						LocalData.Data.Stats.Gold -= price
						UpdateGoldVisual(LocalData.Data.Stats.Gold)
						UpdateAllPasses()

						task.spawn(function()
							local ok = F2PEvents:WaitForChild("Purchase"):InvokeServer(gp.Name)
							if not ok then
								LocalData.Data.Gamepasses[gp.Name] = false
								LocalData.Data.Stats.Gold += price
								UpdateGoldVisual(LocalData.Data.Stats.Gold)
								UpdateAllPasses()
								LocalSoundStorage:WaitForChild("Error_Sound"):Play()
							end
						end)
					end)
					table.insert(ShopMenuHanlder.GpConns, NewConn)
				end
			else
				local IsTransform = Transformations[gp.Name]
				if IsTransform then
					local OwnsTransform = false
					if LocalData.Data.Equipments and LocalData.Data.Equipments.OwnedTransformations then
						OwnsTransform = table.find(LocalData.Data.Equipments.OwnedTransformations, gp.Name) ~= nil
					end
					if not OwnsTransform and LocalData.Data.Gamepasses then
						OwnsTransform = LocalData.Data.Gamepasses[gp.Name] == true
					end

					if gp:FindFirstChild("Owned") then
						gp.Owned.Visible = OwnsTransform
					end

					if not OwnsTransform then
						local NewConn = gp.Activated:Connect(function()
							ClickSound:Play()
							MarketplaceEvents:WaitForChild("NativePurchase"):FireServer(gp.Name)
						end)
						table.insert(ShopMenuHanlder.GpConns, NewConn)
					end
				end
			end
		end
	end

	local function UpdateBoostsPage()
		for _, conn in ShopMenuHanlder.BoostConns do
			conn:Disconnect()
			conn = nil
		end
		for _, boost in BoostsPage:GetChildren() do
			if not boost:IsA("ImageButton") then
				continue
			end
			local IsBoost = BoostsInfo[boost.Name]
			if IsBoost and boost.Visible then
				local Buy1Button = boost:FindFirstChild("Buy1")
				local Buy2Button = boost:FindFirstChild("Buy2")
				local Buy3Button = boost:FindFirstChild("Buy3")

				local buy1_conn
				local buy2_conn
				local buy3_conn

				buy1_conn = Buy1Button.Activated:Connect(function()
					ClickSound:Play()
					MarketplaceEvents:WaitForChild("NativePurchase"):FireServer(boost.Name)
				end)

				buy2_conn = Buy2Button.Activated:Connect(function()
					ClickSound:Play()
					MarketplaceEvents:WaitForChild("NativePurchase"):FireServer(boost.Name)
				end)

				buy3_conn = Buy3Button.Activated:Connect(function()
					ClickSound:Play()
					MarketplaceEvents:WaitForChild("NativePurchase"):FireServer(boost.Name)
				end)

				table.insert(ShopMenuHanlder.BoostConns, buy1_conn)
				table.insert(ShopMenuHanlder.BoostConns, buy2_conn)
				table.insert(ShopMenuHanlder.BoostConns, buy3_conn)
			end
		end
	end

	UpdateGoldVisual(LocalData.Data.Stats.Gold)
	UpdateAllPasses()
	ShopMenuHanlder.UpdateAllCoins()
	UpdateShopTitle()

	local Closeconn
	local switchcoinsconn
	local switchgpconn
	local clientconn
	local swtichconn
	local f2pconn
	local SwitchToBoostsConn

	f2pconn = F2PEvents:WaitForChild("Update").OnClientEvent:Connect(function(gold: number)
		if LocalData.Data and LocalData.Data.Stats then
			LocalData.Data.Stats.Gold = gold
		end
		UpdateGoldVisual(gold)
	end)

	swtichconn = SwitchCorner:WaitForChild("Btn").Activated:Connect(function()
		ClickSound:Play()
		ShopMenuHanlder.CurrentShopState = ShopMenuHanlder.CurrentShopState == "Robux" and "F2P" or "Robux"
		UpdateSwitchButtonVisual()
		UpdateShopTitle()
		UpdateAllPasses()
		ShopMenuHanlder.UpdateAllCoins()
		if ShopMenuHanlder.CurrentShopState == "Robux" then
			SwitchGoldObratnoSly()
		else
			SwitchGoldKrutoiSly()
		end
	end)

	Closeconn = Close.Activated:Connect(function()
		ClickSound:Play()
		ShopGui.Visible = false
	end)

	switchcoinsconn = SwitchToCoins.Activated:Connect(function()
		ClickSound:Play()
		CloseAllPages()
		ShopMenuHanlder.UpdateAllCoins()
		UpdateShopTitle()
		ShopPageList:WaitForChild("Coin").Visible = true
	end)

	SwitchToBoostsConn = SwitchToBoosts.Activated:Connect(function()
		ClickSound:Play()
		CloseAllPages()
		UpdateBoostsPage()
		UpdateShopTitle()
		ShopPageList:WaitForChild("Boosts").Visible = true
	end)

	switchgpconn = SwitchToGamepasses.Activated:Connect(function()
		ClickSound:Play()
		CloseAllPages()
		UpdateAllPasses()
		UpdateShopTitle()
		ShopPageList:WaitForChild("Shop").Visible = true
	end)

	clientconn = MarketplaceEvents.ClientMessage.OnClientEvent:Connect(function(tp)
		if tp == "SuccessPurchase" then
			GpPurchaseSound:Play()
			UpdateAllPasses()
			UpdateShopTitle()
		end
	end)

	table.insert(ShopMenuHanlder.Connections, Closeconn)
	table.insert(ShopMenuHanlder.Connections, switchcoinsconn)
	table.insert(ShopMenuHanlder.Connections, switchgpconn)
	table.insert(ShopMenuHanlder.Connections, clientconn)
	table.insert(ShopMenuHanlder.Connections, swtichconn)
	table.insert(ShopMenuHanlder.Connections, f2pconn)
	table.insert(ShopMenuHanlder.Connections, SwitchToBoostsConn)
end

function ShopMenuHanlder:Stop()
	for _, conn in ShopMenuHanlder.Connections do
		conn:Disconnect()
		conn = nil
	end
	for _, conn in ShopMenuHanlder.GpConns do
		conn:Disconnect()
		conn = nil
	end
	for _, conn in ShopMenuHanlder.CoinsConns do
		conn:Disconnect()
		conn = nil
	end
end

return ShopMenuHanlder;