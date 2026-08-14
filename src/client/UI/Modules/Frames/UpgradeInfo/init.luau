local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UpgradeMenu = {};

local ClickSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound")
local StagePurchaseSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Stage")
local ErrorSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Error_Sound")
local PurchaseSound = SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("BuyItemSuccess_Sound")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Public = Shared:WaitForChild("Public")
local Utils = Shared:WaitForChild("Utils")
local Events = ReplicatedStorage:WaitForChild("Events")
local MarketplaceEvents = Events:WaitForChild("Marketplace")
local ShopEvent = Events:WaitForChild("Shop")
local NativePurchase = MarketplaceEvents:WaitForChild("NativePurchase")
local LocalData = require(Client:WaitForChild("LocalData"))
local TransformationList = require(Public:WaitForChild("Transformations"))
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer.PlayerGui

local UpdateWeightBtnVisual = require(script.UpdateWeightBtnVisual)
local UpdateStageBtnVisual = require(script.UpdateStageBtnVisual)
local UpdateBuyButton = require(script.UpdateBuyButton)
local PlayButtonError = require(script.PlayButtonError)
local SaveWaitForUpdateStageInData = require(script.SaveWaitForUpdateStageInData)
local WaitForBestValue = require(script.WaitForBestValue)
local UpdateDnaBtnVisual = require(script.UpdateDnaBtnVisual)
local UpdateTransBtnVisual = require(script.UpdateTransBtnVisual)
local GetTransformDetail = require(Utils:WaitForChild("GetTransformDetail"))

local Connections = {};

function UpgradeMenu:Init()
	local MainGui = PlayerGui:WaitForChild("Main_Gui")
	local UpgradeInfo = MainGui:WaitForChild("UpgradeInfo_Frame")
	local UpgradeMenu = MainGui:WaitForChild("UpgradeMenu_Frame")
	local PageList = UpgradeInfo:WaitForChild("PageList")
	local CloseBtn = UpgradeInfo:WaitForChild("Back")
	UpgradeInfo:WaitForChild("Detail")

	local closeconn
	closeconn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		UpgradeInfo.Visible = false
		UpgradeMenu.Visible = true
	end)
	table.insert(Connections, closeconn)

	local Page01 = PageList:WaitForChild("Page01")
	local Page02 = PageList:WaitForChild("Page02")
	local Page03 = PageList:WaitForChild("Page03")
	local Page04 = PageList:WaitForChild("Page04")

	if LocalPlayer.Character then
		LocalPlayer.Character:WaitForChild("Humanoid")
	else
		LocalPlayer.CharacterAdded:Wait()
		LocalPlayer.Character:WaitForChild("Humanoid")
	end

	local CurrentItemImageTween = nil
	local LastScaledItm = nil

	local function ConnectHoverScale(Btn)
		local EnterConn
		local LeaveConn
		EnterConn = Btn.MouseEnter:Connect(function()
			LastScaledItm = Btn
			if not Btn:GetAttribute("OrgSize") then
				Btn:SetAttribute("OrgSize", Btn.ItemImage.Size)
			end
			local ScaledSize = UDim2.new(Btn:GetAttribute("OrgSize").X.Scale * 1.2, 0, 
				Btn:GetAttribute("OrgSize").Y.Scale * 1.2, 0)
			TweenService:Create(
				Btn.ItemImage,
				TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Size = ScaledSize}
			):Play()
		end)
		LeaveConn = Btn.MouseLeave:Connect(function()
			if not LastScaledItm then
				return
			end
			if not LastScaledItm:GetAttribute("OrgSize") then
				return
			end
			TweenService:Create(
				LastScaledItm.ItemImage,
				TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Size = LastScaledItm:GetAttribute("OrgSize")}
			):Play()
			LastScaledItm = nil
		end)
		table.insert(Connections, EnterConn)
		table.insert(Connections, LeaveConn)
	end

	local function PlayDetailImageTween()
		if CurrentItemImageTween then
			CurrentItemImageTween:Cancel()
		end
		UpgradeInfo.Detail.SelectedImage.Size = UDim2.new()
		CurrentItemImageTween = TweenService:Create(
			UpgradeInfo.Detail.SelectedImage,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Size = UDim2.new(0.6, 0, 0.6, 0)}
		);
		CurrentItemImageTween:Play()
		CurrentItemImageTween.Completed:Wait()
		CurrentItemImageTween = TweenService:Create(
			UpgradeInfo.Detail.SelectedImage,
			TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Size = UDim2.new(0.5, 0, 0.5, 0)}
		);
		CurrentItemImageTween:Play()
	end

	for Id, Itm in ClientDataStorage.Income_Item do
		local ItemBtn = Page01:FindFirstChild(Itm.Name)
		if ItemBtn then
			ItemBtn.tlName.Text = Itm.Name
			UpdateWeightBtnVisual(Itm, Page01, Id)
			ConnectHoverScale(ItemBtn)
			local itmconn
			local itm2conn
			itmconn = ItemBtn.Activated:Connect(function()
				ClickSound:Play()
				PlayButtonError.ErrorTime = nil
				UpgradeInfo.Detail.BuyButton.Visible = true
				UpgradeInfo.Detail.SelectedDetail.Text = "Muscle Gain: " .. ClientDataStorage.AddComas(Itm.MuscleGain)
				UpgradeInfo.Detail.SelectedDetail.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Text = tonumber(Itm.Price) and tonumber(Itm.Price) > 0 and ClientDataStorage.AddComas(Itm.Price) or tonumber(Itm.Price) == 0 and "Free" or Itm.Price
				UpgradeInfo.Detail.cash.Visible = tonumber(Itm.Price) and tonumber(Itm.Price) > 0 or false
				UpgradeInfo.Detail.SelectedName.Visible = true
				UpgradeInfo.Detail.SelectedName.Text = Itm.Name
				UpgradeInfo.Detail.SelectedImage.Image = ItemBtn.ItemImage.Image
				UpgradeInfo.Detail.SelectedImage.Visible = true
				ItemBtn.ItemImage.Size = ItemBtn:GetAttribute("OrgSize")
				local OldEquipped = nil
				local OldEquippedData = nil
				if UpgradeInfo.Detail.SelectedItem.Value == "Tool" and UpgradeInfo.Detail.SelectedItemNumber.Value then
					OldEquipped = UpgradeInfo.Detail.SelectedItemNumber.Value
					OldEquippedData = ClientDataStorage.Income_Item[OldEquipped]
				end
				UpgradeInfo.Detail.SelectedItem.Value = "Tool"
				UpgradeInfo.Detail.SelectedItemNumber.Value = Id
				if OldEquipped and OldEquipped ~= Id then
					UpdateWeightBtnVisual(OldEquippedData, Page01, OldEquipped)
				end
				UpdateWeightBtnVisual(Itm, Page01, Id)
				UpdateBuyButton("Tool", UpgradeInfo, Id)
				if Itm.VipItem and not LocalData.Data.Gamepasses["VIP"] then
					NativePurchase:FireServer("VIP")
				end
				PlayDetailImageTween()
			end)
			itm2conn = ItemBtn.MouseButton1Down:Connect(function()
				local OldEquipped = nil
				local OldEquippedData = nil
				if UpgradeInfo.Detail.SelectedItem.Value == "Tool" and UpgradeInfo.Detail.SelectedItemNumber.Value then
					OldEquipped = UpgradeInfo.Detail.SelectedItemNumber.Value
					OldEquippedData = ClientDataStorage.Income_Item[OldEquipped]
				end
				UpgradeInfo.Detail.SelectedItem.Value = "Tool"
				UpgradeInfo.Detail.SelectedItemNumber.Value = Id
				if OldEquipped then
					UpdateWeightBtnVisual(OldEquippedData, Page01, OldEquipped)
				end
				UpdateWeightBtnVisual(Itm, Page01, Id)
				UpdateBuyButton("Tool", UpgradeInfo, Id)
			end)
			table.insert(Connections, itmconn)
			table.insert(Connections, itm2conn)
		end
	end

	for _, Stg in ClientDataStorage.Stage_Item do
		local StageBtn = Page03:FindFirstChild(Stg.Name)
		if StageBtn then
			local Id = Stg.ID
			StageBtn.tlName.Text = Stg.Name
			UpdateStageBtnVisual(Stg, Page03, Id)
			ConnectHoverScale(StageBtn)
			local stgconn
			stgconn = StageBtn.Activated:Connect(function()
				ClickSound:Play()
				PlayButtonError.ErrorTime = nil
				local OldStage = nil
				local OldStageData = nil
				if UpgradeInfo.Detail.SelectedItem.Value == "Stage" and UpgradeInfo.Detail.SelectedItemNumber.Value then
					OldStage = UpgradeInfo.Detail.SelectedItemNumber.Value
					OldStageData = ClientDataStorage.Stage_Item[OldStage]
				end
				UpgradeInfo.Detail.BuyButton.Visible = true
				UpgradeInfo.Detail.SelectedDetail.Text = "X" .. ClientDataStorage.AddComas(Stg.Multiplier) .. ' HP, DMG, GAIN X' .. tostring(math.round(Stg.WalkSpeed/16)) .. " Speed"
				UpgradeInfo.Detail.SelectedDetail.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Text = tonumber(Stg.Price) and tonumber(Stg.Price) > 0 and ClientDataStorage.AddComas(Stg.Price) or tonumber(Stg.Price) == 0 and "Free" or Stg.Price
				UpgradeInfo.Detail.cash.Visible = tonumber(Stg.Price) and tonumber(Stg.Price) > 0 or false
				UpgradeInfo.Detail.SelectedName.Visible = true
				UpgradeInfo.Detail.SelectedName.Text = Stg.Name
				UpgradeInfo.Detail.SelectedImage.Image = StageBtn.ItemImage.Image
				UpgradeInfo.Detail.SelectedImage.Visible = true
				UpgradeInfo.Detail.SelectedItem.Value = "Stage"
				UpgradeInfo.Detail.SelectedItemNumber.Value = Id
				if OldStage and OldStage ~= Id then
					UpdateStageBtnVisual(OldStageData, Page03, OldStage)
				end
				UpdateStageBtnVisual(Stg, Page03, Id)
				UpdateBuyButton("Stage", UpgradeInfo, Id)
				PlayDetailImageTween()
			end)
			table.insert(Connections, stgconn)
		end
	end

	local function UpdateTransform()
		for Id, Trans in TransformationList do
			local TransBtn = Page04:FindFirstChild(Id)
			if TransBtn then
				TransBtn.tlName.Text = Id
				TransBtn.Visible = true
				UpdateTransBtnVisual(Trans, Page04, Id)
				ConnectHoverScale(TransBtn)
				local transconn
				transconn = TransBtn.Activated:Connect(function()
					local OldTrans = nil
					local OldTransData = nil
					if UpgradeInfo.Detail.SelectedItem.Value == "Transformation" and UpgradeInfo.Detail.SelectedItemStr.Value then
						OldTrans = UpgradeInfo.Detail.SelectedItemStr.Value
						OldTransData = TransformationList[OldTrans]
					end
					UpgradeInfo.Detail.BuyButton.Visible = table.find(LocalData.Data.Equipments.OwnedTransformations, Id) or Trans.ProductID
					UpgradeInfo.Detail.SelectedImage.Visible = true
					UpgradeInfo.Detail.SelectedImage.Image = TransBtn.ItemImage.Image
					UpgradeInfo.Detail.cash.Visible = false
					UpgradeInfo.Detail.SelectedDetail.Visible = true
					UpgradeInfo.Detail.SelectedDetail.Text = GetTransformDetail(Trans)
					if TransBtn:FindFirstChild("Gain") or TransBtn:FindFirstChild("Muscle") then
						UpgradeInfo.Detail.SelectedGain.Visible = Trans.BoostingType == "Gain" and true or false
						UpgradeInfo.Detail.SelectedMuscleGain.Visible = Trans.BoostingType == "Gain" and true or false
						UpgradeInfo.Detail.SelectedGain.Text = "PERMA " .. (TransBtn:FindFirstChild("Gain") and TransBtn.Gain.Text .. " HP & DMG" or "")
						UpgradeInfo.Detail.SelectedMuscleGain.Text = "PERMA " .. (TransBtn:FindFirstChild("Muscle") and TransBtn.Muscle.Text .. " GAIN" or "")
					else
						UpgradeInfo.Detail.SelectedGain.Visible = false
						UpgradeInfo.Detail.SelectedMuscleGain.Visible = false
					end
					UpgradeInfo.Detail.SelectedName.Visible = true
					UpgradeInfo.Detail.SelectedName.Text = TransBtn.Name
					UpgradeInfo.Detail.SelectedPrice.Visible = false
					UpgradeInfo.Detail.SelectedItem.Value = "Transformation"
					UpgradeInfo.Detail.SelectedItemNumber.Value = 0
					UpgradeInfo.Detail.SelectedItemStr.Value = Id
					if OldTrans and OldTrans ~= Id and OldTransData then
						UpdateTransBtnVisual(OldTransData, Page04, OldTrans)
					end
					UpdateTransBtnVisual(Trans, Page04, Id)
					UpdateBuyButton("Transform", UpgradeInfo, Id)
					PlayDetailImageTween()
				end)

				table.insert(Connections, transconn)
			end
		end
	end

	UpdateTransform()

	local ReciveTransUpdtConn
	ReciveTransUpdtConn = Events:WaitForChild("Transform"):WaitForChild("Update").OnClientEvent:Connect(function()
		UpdateTransform()
	end)

	table.insert(Connections, ReciveTransUpdtConn)

	-- Buying the VIP gamepass (prompted from selecting the Dumbbell) only syncs
	-- LocalData.Data.Gamepasses; nothing else was refreshing the Dumbbell/Chair
	-- buttons afterward, so Chair stayed locked until Dumbbell was equipped.
	local ReciveVipPurchaseConn
	ReciveVipPurchaseConn = MarketplaceEvents:WaitForChild("ClientMessage").OnClientEvent:Connect(function(tp)
		if tp == "SuccessPurchase" then
			local DumbbellData = ClientDataStorage.Income_Item[11]
			local ChairData = ClientDataStorage.Income_Item[12]
			if DumbbellData then
				UpdateWeightBtnVisual(DumbbellData, Page01, 11)
			end
			if ChairData then
				UpdateWeightBtnVisual(ChairData, Page01, 12)
			end
		end
	end)
	table.insert(Connections, ReciveVipPurchaseConn)

	for Id, Dna in ClientDataStorage.Bag_Item do
		local DnaBtn = Page02:FindFirstChild(Dna.Name)
		if DnaBtn then
			DnaBtn.tlName.Text = Dna.Name
			UpdateDnaBtnVisual(Dna, Page02, Id)
			DnaBtn.Visible = true
			ConnectHoverScale(DnaBtn)
			local dnaconn
			dnaconn = DnaBtn.Activated:Connect(function()
				ClickSound:Play()
				PlayButtonError.ErrorTime = nil
				local OldDna = nil
				local OldDnaData = nil
				if UpgradeInfo.Detail.SelectedItem.Value == "Dna" and UpgradeInfo.Detail.SelectedItemNumber.Value then
					OldDna = UpgradeInfo.Detail.SelectedItemNumber.Value
					OldDnaData = ClientDataStorage.Bag_Item[OldDna]
				end
				UpgradeInfo.Detail.BuyButton.Visible = true
				UpgradeInfo.Detail.SelectedDetail.Text = "Capacity: " .. ClientDataStorage.AddComas(Dna.Capacity)
				UpgradeInfo.Detail.SelectedDetail.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Visible = true
				UpgradeInfo.Detail.SelectedPrice.Text = tonumber(Dna.Price) and tonumber(Dna.Price) > 0 and ClientDataStorage.AddComas(Dna.Price) or tonumber(Dna.Price) == 0 and "Free" or Dna.Price
				UpgradeInfo.Detail.cash.Visible = tonumber(Dna.Price) and tonumber(Dna.Price) > 0 or false
				UpgradeInfo.Detail.SelectedName.Visible = true
				UpgradeInfo.Detail.SelectedName.Text = Dna.Name
				UpgradeInfo.Detail.SelectedImage.Image = DnaBtn.ItemImage.Image
				UpgradeInfo.Detail.SelectedImage.Visible = true
				UpgradeInfo.Detail.SelectedItem.Value = "Dna"
				UpgradeInfo.Detail.SelectedItemNumber.Value = Id
				if OldDna and OldDna ~= Id then
					UpdateDnaBtnVisual(OldDnaData, Page02, OldDna)
				end
				UpdateDnaBtnVisual(Dna, Page02, Id)
				UpdateBuyButton("Dna", UpgradeInfo, Id)
				if Dna.VipItem and not LocalData.Data.Gamepasses["VIP"] then
					NativePurchase:FireServer("VIP")
				elseif Dna.Name == "Apophis" and not LocalData.Data.Gamepasses["InfiniteSize"] then
					NativePurchase:FireServer("InfiniteSize")
				end
				PlayDetailImageTween()
			end)
			table.insert(Connections, dnaconn)
		end
	end

	local cnn

	local function purchaseorequip(double: boolean?)
		local SellectedItmType = UpgradeInfo.Detail.SelectedItem.Value
		local SellectedItm = UpgradeInfo.Detail.SelectedItemNumber.Value
		local SellectedItmStr = UpgradeInfo.Detail.SelectedItemStr.Value
		local OldEquippedId = LocalData.Data.Equipments.CurrentItem
		local OldDnaId = LocalData.Data.Equipments.CurrentDna
		local OldTransformId = LocalData.Data.Equipments.EquippedTransformation
		if SellectedItm and SellectedItmType then
			ClickSound:Play()
			if SellectedItmType == "Tool" then
				if table.find(LocalData.Data.Equipments.ItemsOwned, SellectedItm) or SellectedItm == 11 then
					local EquipResult = ShopEvent:InvokeServer("Equip", SellectedItmType, SellectedItm)
					if EquipResult then
						task.wait(.05)
						local SelectedItmData = ClientDataStorage.Income_Item[SellectedItm]
						local OldItemData = ClientDataStorage.Income_Item[OldEquippedId]
						UpdateBuyButton("Tool", UpgradeInfo, SellectedItm)
						UpdateWeightBtnVisual(SelectedItmData, Page01, SellectedItm)
						UpdateWeightBtnVisual(OldItemData, Page01, OldEquippedId)
						if SellectedItm == 11 then
							local NextItemData = ClientDataStorage.Income_Item[12]
							UpdateWeightBtnVisual(NextItemData, Page01, 12)
						end
					else
						table.remove(LocalData.Data.Equipments.ItemsOwned, SellectedItm)
						if double then
							PlayButtonError:Play(UpgradeInfo)
						else
							purchaseorequip(true)
						end
					end
				else
					if LocalData.Data.Equipments.BestItem + 1 >= SellectedItm or (SellectedItm == 12 and LocalData.Data.Equipments.BestItem == 10) or SellectedItm == 11 then
						local PurchaseResult = ShopEvent:InvokeServer("Purchase", SellectedItmType, SellectedItm)
						if PurchaseResult then
							WaitForBestValue(function() return LocalData.Data.Equipments.BestItem end, SellectedItm)
							PurchaseSound:Play()
							local SelectedItmData = ClientDataStorage.Income_Item[SellectedItm]
							local OldItemData = ClientDataStorage.Income_Item[OldEquippedId]
							UpdateBuyButton("Tool", UpgradeInfo, SellectedItm)
							UpdateWeightBtnVisual(SelectedItmData, Page01, SellectedItm)
							UpdateWeightBtnVisual(OldItemData, Page01, OldEquippedId)
							if SellectedItm == 10 then
								local twentydata = ClientDataStorage.Income_Item[12]
								UpdateWeightBtnVisual(twentydata, Page01, 12)
							end
							if LocalData.Data.Equipments.BestItem == SellectedItm then
								local NextItemData = ClientDataStorage.Income_Item[SellectedItm+1]
								UpdateWeightBtnVisual(NextItemData, Page01, SellectedItm + 1)
							end
						else
							PlayButtonError:Play(UpgradeInfo)
						end
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				end
			elseif SellectedItmType == "Stage" then
				if LocalData.Data.Equipments.BestStage >= SellectedItm then
					local EquipResult = ShopEvent:InvokeServer("Equip", SellectedItmType, SellectedItm)
					if EquipResult then
						task.wait(.05)
						local SelectedStageData = ClientDataStorage.Stage_Item[SellectedItm]
						local OldStageData = ClientDataStorage.Stage_Item[OldEquippedId]
						UpdateBuyButton("Stage", UpgradeInfo, SellectedItm)
						UpdateStageBtnVisual(SelectedStageData, Page03, SellectedItm)
						UpdateStageBtnVisual(OldStageData, Page03, OldEquippedId)
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				elseif (LocalData.Data.Equipments.BestStage + 1 == SellectedItm) or (ClientDataStorage.Reborns[LocalData.Data.Stats.Reborns].Stage + 1 >= SellectedItm) then
					local OldStageId = LocalData.Data.Equipments.BestStage
					local SavedItemsOwnedData = LocalData.Data.Equipments.ItemsOwned
					local BuyResult = ShopEvent:InvokeServer("Purchase", SellectedItmType, SellectedItm)
					if BuyResult then
						task.wait(.05)
						local WaitResult = SaveWaitForUpdateStageInData(OldStageId, SellectedItm)
						if not WaitResult then
							LocalData.Data.Equipments.BestStage = SellectedItm
						end
						PurchaseSound:Play()
						StagePurchaseSound:Play()
						local SelectedStageData = ClientDataStorage.Stage_Item[SellectedItm+1]
						local NextStageData = ClientDataStorage.Stage_Item[SellectedItm + 2]
						local OldStageData = ClientDataStorage.Stage_Item[OldStageId+1]
						UpdateBuyButton("Stage", UpgradeInfo, SellectedItm)
						UpdateStageBtnVisual(SelectedStageData, Page03, SellectedItm)
						UpdateStageBtnVisual(OldStageData, Page03, OldStageId)
						UpdateStageBtnVisual(NextStageData, Page03, SellectedItm + 1)
						for _, ItmId in SavedItemsOwnedData do
							local ItmData = ClientDataStorage.Income_Item[ItmId]
							UpdateWeightBtnVisual(ItmData, Page01, ItmId)
						end
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				elseif LocalData.Data.Equipments.BestStage + 1 < SellectedItm then
					PlayButtonError:Play(UpgradeInfo)
				end
			elseif SellectedItmType == "Dna" then
				if table.find(LocalData.Data.Equipments.OwnedDnas, SellectedItm) or (SellectedItm == 8 and LocalData.Data.Gamepasses["VIP"]) or (SellectedItm == #ClientDataStorage.Bag_Item and LocalData.Data.Gamepasses["InfiniteSize"]) then
					local EquipResult = ShopEvent:InvokeServer("Equip", SellectedItmType, SellectedItm)
					if EquipResult then
						task.wait(.05)
						local SelectedItmData = ClientDataStorage.Bag_Item[SellectedItm]
						local OldItemData = ClientDataStorage.Bag_Item[OldDnaId]
						UpdateBuyButton("Dna", UpgradeInfo, SellectedItm)
						UpdateDnaBtnVisual(SelectedItmData, Page02, SellectedItm)
						UpdateDnaBtnVisual(OldItemData, Page02, OldDnaId)
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				else
					local CanBuy = SellectedItm <= 9 and LocalData.Data.Gamepasses["VIP"]
					if CanBuy or LocalData.Data.Equipments.BestDna + 1 >= SellectedItm or (SellectedItm == 9 and LocalData.Data.Equipments.BestDna == 7) or SellectedItm == 8 or SellectedItm == #ClientDataStorage.Bag_Item then
						local PurchaseResult = ShopEvent:InvokeServer("Purchase", SellectedItmType, SellectedItm)
						if PurchaseResult then
							WaitForBestValue(function() return LocalData.Data.Equipments.BestDna end, SellectedItm)
							PurchaseSound:Play()
							local SelectedItmData = ClientDataStorage.Bag_Item[SellectedItm]
							local OldItemData = ClientDataStorage.Bag_Item[OldDnaId]
							UpdateBuyButton("Tool", UpgradeInfo, SellectedItm)
							UpdateDnaBtnVisual(SelectedItmData, Page02, SellectedItm)
							UpdateDnaBtnVisual(OldItemData, Page02, OldDnaId)
							if SellectedItm == 7 then
								local twentydata = ClientDataStorage.Bag_Item[9]
								UpdateDnaBtnVisual(twentydata, Page02, 9)
							end
							if LocalData.Data.Equipments.BestDna == SellectedItm then
								local NextItemData = ClientDataStorage.Bag_Item[SellectedItm+1]
								UpdateDnaBtnVisual(NextItemData, Page02, SellectedItm + 1)
							end
						else
							PlayButtonError:Play(UpgradeInfo)
						end
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				end
			elseif SellectedItmType == "Transformation" and SellectedItmStr then
				if table.find(LocalData.Data.Equipments.OwnedTransformations, SellectedItmStr) then
					local EquipResult = ShopEvent:InvokeServer("Equip", SellectedItmType, SellectedItmStr)
					if EquipResult then
						task.wait(.05)
						local SellectedTransformData = TransformationList[SellectedItmStr]
						local OldTransformationData = TransformationList[OldTransformId]
						UpdateBuyButton("Transform", UpgradeInfo, SellectedItmStr)
						if not SellectedTransformData then
							return
						end
						UpdateTransBtnVisual(SellectedTransformData, Page04, SellectedItmStr)
						if OldTransformationData then
							UpdateTransBtnVisual(OldTransformationData, Page04, OldTransformId)
						end
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				else
					MarketplaceEvents:FindFirstChild("NativePurchase"):FireServer(SellectedItmStr)
				end
			end
		end
	end

	cnn = UpgradeInfo.Detail.BuyButton.MouseButton1Click:Connect(function()
		purchaseorequip()
	end)

	table.insert(Connections, cnn)
end

function UpgradeMenu:Stop()
	for _, conn in Connections do
		conn:Disconnect()
		conn = nil
	end
end

return UpgradeMenu;