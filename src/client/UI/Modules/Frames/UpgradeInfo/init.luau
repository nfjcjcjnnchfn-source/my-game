local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local UpgradeMenu = {};

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local StagePurchaseSound = LocalSoundStorage:WaitForChild("Stage")
local PurchaseSound = LocalSoundStorage:WaitForChild("BuyItemSuccess_Sound")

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
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")
local LocalData = require(Client:WaitForChild("LocalData"))
local TransformationList = require(Public:WaitForChild("Transformations"))
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer.PlayerGui

local UpdateWeightBtnVisual = require(script.UpdateWeightBtnVisual)
local UpdateStageBtnVisual = require(script.UpdateStageBtnVisual)
local UpdateBuyButton = require(script.UpdateBuyButton)
local PlayButtonError = require(script.PlayButtonError)
local UpdateDnaBtnVisual = require(script.UpdateDnaBtnVisual)
local UpdateTransBtnVisual = require(script.UpdateTransBtnVisual)
local GetTransformDetail = require(Utils:WaitForChild("GetTransformDetail"))

local PAGE_TYPES = {
	["Page01"] = "Tool",
	["Page02"] = "Dna",
	["Page03"] = "Stage",
	["Page04"] = "Transformation",
}

local DETAIL_MANAGED = {
	["BuyButton"] = true,
	["SelectedImage"] = true,
	["SelectedName"] = true,
	["SelectedPrice"] = true,
	["SelectedDetail"] = true,
	["SelectedGain"] = true,
	["SelectedMuscleGain"] = true,
	["cash"] = true,
	["SelectedItem"] = true,
	["SelectedItemNumber"] = true,
	["SelectedItemStr"] = true,
}

local Connections = {};
local Selection = {};

local function HideExtras(Detail)
	for _, child in Detail:GetChildren() do
		if not DETAIL_MANAGED[child.Name] and child:IsA("GuiObject") then
			child.Visible = false
		end
	end
end

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function PassKey(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

local function HasPass(key)
	if not key then
		return false
	end
	local dt = LocalData.Data
	if not dt or not dt.Gamepasses then
		return false
	end
	return dt.Gamepasses[key] == true
end

local function IsReady()
	local dt = LocalData.Data
	return LocalData.IsLoaded == true and type(dt) == "table" and type(dt.Equipments) == "table"
end

local function CoinRank(list, id)
	local rank = 0
	for index, data in ipairs(list) do
		if index > id then
			break
		end
		if not IsSpecial(data) then
			rank += 1
		end
	end
	return rank
end

local function BestCoinId(list, best, owned)
	if type(best) ~= "number" or best % 1 ~= 0 or best < 1 then
		best = 1
	end
	local data = list[best]
	if data and not IsSpecial(data) then
		return best
	end
	local fallback = 1
	if type(owned) == "table" then
		for _, entry in ipairs(owned) do
			if type(entry) == "number" then
				local entryData = list[entry]
				if entryData and not IsSpecial(entryData) and entry > fallback then
					fallback = entry
				end
			end
		end
	end
	return fallback
end

local function DnaOwnKey(data, id)
	if data.GamePassItem then
		return data.Name
	end
	return id
end

local function OwnsTool(id)
	local data = ClientDataStorage.Income_Item[id]
	if not data then
		return false
	end
	if IsSpecial(data) then
		return HasPass(PassKey(data))
	end
	if not IsReady() then
		return false
	end
	return table.find(LocalData.Data.Equipments.ItemsOwned, id) ~= nil
end

local function OwnsDna(id)
	local data = ClientDataStorage.Bag_Item[id]
	if not data then
		return false
	end
	if IsSpecial(data) then
		return HasPass(PassKey(data))
	end
	if not IsReady() then
		return false
	end
	return table.find(LocalData.Data.Equipments.OwnedDnas, id) ~= nil
end

local function ToolUnlocked(id)
	local Items = ClientDataStorage.Income_Item
	local data = Items[id]
	if not data then
		return false
	end
	if IsSpecial(data) then
		return true
	end
	if not IsReady() then
		return false
	end
	local eq = LocalData.Data.Equipments
	local best = BestCoinId(Items, eq.BestItem, eq.ItemsOwned)
	return CoinRank(Items, id) <= CoinRank(Items, best) + 1
end

local function DnaUnlocked(id)
	local Bag = ClientDataStorage.Bag_Item
	local data = Bag[id]
	if not data then
		return false
	end
	if IsSpecial(data) then
		return true
	end
	if not IsReady() then
		return false
	end
	local eq = LocalData.Data.Equipments
	local best = BestCoinId(Bag, eq.BestDna, eq.OwnedDnas)
	return CoinRank(Bag, id) <= CoinRank(Bag, best) + 1
end

local function FindStage(id)
	local direct = ClientDataStorage.Stage_Item[id + 1]
	if direct and direct.ID == id then
		return direct
	end
	for _, Stg in ClientDataStorage.Stage_Item do
		if Stg.ID == id then
			return Stg
		end
	end
	return nil
end

function UpgradeMenu.OpenPage(_) end

function UpgradeMenu.ClearSelection() end

function UpgradeMenu:Init()
	local MainGui = PlayerGui:WaitForChild("Main_Gui")
	local UpgradeInfo = MainGui:WaitForChild("UpgradeInfo_Frame")
	local UpgradeFrame = MainGui:WaitForChild("UpgradeMenu_Frame")
	local PageList = UpgradeInfo:WaitForChild("PageList")
	local CloseBtn = UpgradeInfo:WaitForChild("Back")
	local Detail = UpgradeInfo:WaitForChild("Detail")

	HideExtras(Detail)

	local closeconn
	closeconn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		UpgradeInfo.Visible = false
		UpgradeFrame.Visible = true
	end)
	table.insert(Connections, closeconn)

	local Page01 = PageList:WaitForChild("Page01")
	local Page02 = PageList:WaitForChild("Page02")
	local Page03 = PageList:WaitForChild("Page03")
	local Page04 = PageList:WaitForChild("Page04")

	local Pending = nil
	local CurrentItemImageTween = nil
	local LastScaledItm = nil

	local function RefreshWeights()
		if not IsReady() then
			return
		end
		for Id, Itm in ClientDataStorage.Income_Item do
			UpdateWeightBtnVisual(Itm, Page01, Id)
		end
	end

	local function RefreshDnas()
		if not IsReady() then
			return
		end
		for Id, Dna in ClientDataStorage.Bag_Item do
			UpdateDnaBtnVisual(Dna, Page02, Id)
		end
	end

	local function RefreshStages()
		if not IsReady() then
			return
		end
		for _, Stg in ClientDataStorage.Stage_Item do
			UpdateStageBtnVisual(Stg, Page03, Stg.ID)
		end
	end

	local function RefreshBuyButton()
		if not IsReady() then
			return
		end
		local ItmType = Detail.SelectedItem.Value
		if ItmType == "Tool" or ItmType == "Dna" or ItmType == "Stage" then
			UpdateBuyButton(ItmType, UpgradeInfo, Detail.SelectedItemNumber.Value)
		elseif ItmType == "Transformation" and Detail.SelectedItemStr.Value ~= "" then
			UpdateBuyButton("Transform", UpgradeInfo, Detail.SelectedItemStr.Value)
		end
	end

	local function ClearDetail()
		Detail.BuyButton.Visible = false
		Detail.SelectedImage.Visible = false
		Detail.SelectedName.Visible = false
		Detail.SelectedPrice.Visible = false
		Detail.SelectedDetail.Visible = false
		Detail.SelectedGain.Visible = false
		Detail.SelectedMuscleGain.Visible = false
		Detail.cash.Visible = false
		Detail.SelectedItem.Value = ""
		Detail.SelectedItemNumber.Value = 0
		Detail.SelectedItemStr.Value = ""
		HideExtras(Detail)
	end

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
		Detail.SelectedImage.Size = UDim2.new()
		CurrentItemImageTween = TweenService:Create(
			Detail.SelectedImage,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Size = UDim2.new(0.6, 0, 0.6, 0)}
		);
		CurrentItemImageTween:Play()
		CurrentItemImageTween.Completed:Wait()
		CurrentItemImageTween = TweenService:Create(
			Detail.SelectedImage,
			TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Size = UDim2.new(0.5, 0, 0.5, 0)}
		);
		CurrentItemImageTween:Play()
	end

	local function ShowTool(Id, animate)
		local Itm = ClientDataStorage.Income_Item[Id]
		if not Itm then
			return false
		end
		local ItemBtn = Page01:FindFirstChild(Itm.Name)
		if not ItemBtn then
			return false
		end

		PlayButtonError.ErrorTime = nil
		HideExtras(Detail)

		local OldId = Selection.Tool

		Detail.BuyButton.Visible = true
		Detail.SelectedDetail.Text = "Muscle Gain: " .. ClientDataStorage.AddComas(Itm.MuscleGain)
		Detail.SelectedDetail.Visible = true
		Detail.SelectedPrice.Visible = true
		Detail.SelectedPrice.Text = tonumber(Itm.Price) and tonumber(Itm.Price) > 0 and ClientDataStorage.AddComas(Itm.Price) or tonumber(Itm.Price) == 0 and "Free" or Itm.Price
		Detail.cash.Visible = tonumber(Itm.Price) and tonumber(Itm.Price) > 0 or false
		Detail.SelectedName.Visible = true
		Detail.SelectedName.Text = Itm.Name
		Detail.SelectedImage.Image = ItemBtn.ItemImage.Image
		Detail.SelectedImage.Visible = true
		Detail.SelectedGain.Visible = false
		Detail.SelectedMuscleGain.Visible = false
		ItemBtn.ItemImage.Size = ItemBtn:GetAttribute("OrgSize") or ItemBtn.ItemImage.Size
		Detail.SelectedItem.Value = "Tool"
		Detail.SelectedItemNumber.Value = Id
		Detail.SelectedItemStr.Value = ""

		Selection.Tool = Id
		Pending = nil

		if OldId and OldId ~= Id and ClientDataStorage.Income_Item[OldId] then
			UpdateWeightBtnVisual(ClientDataStorage.Income_Item[OldId], Page01, OldId)
		end
		UpdateWeightBtnVisual(Itm, Page01, Id)
		UpdateBuyButton("Tool", UpgradeInfo, Id)

		if animate then
			task.spawn(PlayDetailImageTween)
		end

		return true
	end

	local function ShowDna(Id, animate)
		local Dna = ClientDataStorage.Bag_Item[Id]
		if not Dna then
			return false
		end
		local DnaBtn = Page02:FindFirstChild(Dna.Name)
		if not DnaBtn then
			return false
		end

		PlayButtonError.ErrorTime = nil
		HideExtras(Detail)

		local OldId = Selection.Dna

		Detail.BuyButton.Visible = true
		Detail.SelectedDetail.Text = "Capacity: " .. ClientDataStorage.AddComas(Dna.Capacity)
		Detail.SelectedDetail.Visible = true
		Detail.SelectedPrice.Visible = true
		Detail.SelectedPrice.Text = tonumber(Dna.Price) and tonumber(Dna.Price) > 0 and ClientDataStorage.AddComas(Dna.Price) or tonumber(Dna.Price) == 0 and "Free" or Dna.Price
		Detail.cash.Visible = tonumber(Dna.Price) and tonumber(Dna.Price) > 0 or false
		Detail.SelectedName.Visible = true
		Detail.SelectedName.Text = Dna.Name
		Detail.SelectedImage.Image = DnaBtn.ItemImage.Image
		Detail.SelectedImage.Visible = true
		Detail.SelectedGain.Visible = false
		Detail.SelectedMuscleGain.Visible = false
		DnaBtn.ItemImage.Size = DnaBtn:GetAttribute("OrgSize") or DnaBtn.ItemImage.Size
		Detail.SelectedItem.Value = "Dna"
		Detail.SelectedItemNumber.Value = Id
		Detail.SelectedItemStr.Value = ""

		Selection.Dna = Id
		Pending = nil

		if OldId and OldId ~= Id and ClientDataStorage.Bag_Item[OldId] then
			UpdateDnaBtnVisual(ClientDataStorage.Bag_Item[OldId], Page02, OldId)
		end
		UpdateDnaBtnVisual(Dna, Page02, Id)
		UpdateBuyButton("Dna", UpgradeInfo, Id)

		if animate then
			task.spawn(PlayDetailImageTween)
		end

		return true
	end

	local function ShowStage(Id, animate)
		local Stg = FindStage(Id)
		if not Stg then
			return false
		end
		local StageBtn = Page03:FindFirstChild(Stg.Name)
		if not StageBtn then
			return false
		end

		PlayButtonError.ErrorTime = nil
		HideExtras(Detail)

		local OldId = Selection.Stage

		Detail.BuyButton.Visible = true
		Detail.SelectedDetail.Text = "X" .. ClientDataStorage.AddComas(Stg.Multiplier) .. ' HP, DMG, GAIN X' .. tostring(math.round(Stg.WalkSpeed / 16)) .. " Speed"
		Detail.SelectedDetail.Visible = true
		Detail.SelectedPrice.Visible = true
		Detail.SelectedPrice.Text = tonumber(Stg.Price) and tonumber(Stg.Price) > 0 and ClientDataStorage.AddComas(Stg.Price) or tonumber(Stg.Price) == 0 and "Free" or Stg.Price
		Detail.cash.Visible = tonumber(Stg.Price) and tonumber(Stg.Price) > 0 or false
		Detail.SelectedName.Visible = true
		Detail.SelectedName.Text = Stg.Name
		Detail.SelectedImage.Image = StageBtn.ItemImage.Image
		Detail.SelectedImage.Visible = true
		Detail.SelectedGain.Visible = false
		Detail.SelectedMuscleGain.Visible = false
		StageBtn.ItemImage.Size = StageBtn:GetAttribute("OrgSize") or StageBtn.ItemImage.Size
		Detail.SelectedItem.Value = "Stage"
		Detail.SelectedItemNumber.Value = Id
		Detail.SelectedItemStr.Value = ""

		Selection.Stage = Id
		Pending = nil

		if OldId and OldId ~= Id then
			local OldStage = FindStage(OldId)
			if OldStage then
				UpdateStageBtnVisual(OldStage, Page03, OldId)
			end
		end
		UpdateStageBtnVisual(Stg, Page03, Id)
		UpdateBuyButton("Stage", UpgradeInfo, Id)

		if animate then
			task.spawn(PlayDetailImageTween)
		end

		return true
	end

	local function ShowTransform(Id, animate)
		if not IsReady() then
			return false
		end
		local Trans = TransformationList[Id]
		if not Trans then
			return false
		end
		local TransBtn = Page04:FindFirstChild(Id)
		if not TransBtn then
			return false
		end

		HideExtras(Detail)

		local OldTrans = Selection.Transformation

		Detail.BuyButton.Visible = table.find(LocalData.Data.Equipments.OwnedTransformations, Id) ~= nil or Trans.ProductID ~= nil
		Detail.SelectedImage.Visible = true
		Detail.SelectedImage.Image = TransBtn.ItemImage.Image
		Detail.cash.Visible = false
		Detail.SelectedDetail.Visible = true
		Detail.SelectedDetail.Text = GetTransformDetail(Trans)

		if TransBtn:FindFirstChild("Gain") or TransBtn:FindFirstChild("Muscle") then
			Detail.SelectedGain.Visible = Trans.BoostingType == "Gain" and true or false
			Detail.SelectedMuscleGain.Visible = Trans.BoostingType == "Gain" and true or false
			Detail.SelectedGain.Text = "PERMA " .. (TransBtn:FindFirstChild("Gain") and TransBtn.Gain.Text .. " HP & DMG" or "")
			Detail.SelectedMuscleGain.Text = "PERMA " .. (TransBtn:FindFirstChild("Muscle") and TransBtn.Muscle.Text .. " GAIN" or "")
		else
			Detail.SelectedGain.Visible = false
			Detail.SelectedMuscleGain.Visible = false
		end

		Detail.SelectedName.Visible = true
		Detail.SelectedName.Text = TransBtn.Name
		Detail.SelectedPrice.Visible = false
		Detail.SelectedItem.Value = "Transformation"
		Detail.SelectedItemNumber.Value = 0
		Detail.SelectedItemStr.Value = Id

		Selection.Transformation = Id
		Pending = nil

		if OldTrans and OldTrans ~= Id and TransformationList[OldTrans] then
			UpdateTransBtnVisual(TransformationList[OldTrans], Page04, OldTrans)
		end
		UpdateTransBtnVisual(Trans, Page04, Id)
		UpdateBuyButton("Transform", UpgradeInfo, Id)

		if animate then
			task.spawn(PlayDetailImageTween)
		end

		return true
	end

	local function RestorePage(pageName)
		if not UpgradeInfo.Parent then
			return
		end

		ClearDetail()

		local itmType = PAGE_TYPES[pageName]
		if not itmType then
			return
		end

		local saved = Selection[itmType]
		if saved == nil then
			return
		end

		local restored = false
		if itmType == "Tool" then
			restored = ShowTool(saved, false)
		elseif itmType == "Dna" then
			restored = ShowDna(saved, false)
		elseif itmType == "Stage" then
			restored = ShowStage(saved, false)
		elseif itmType == "Transformation" then
			restored = ShowTransform(saved, false)
		end

		if not restored then
			Selection[itmType] = nil
			ClearDetail()
		end
	end

	UpgradeMenu.OpenPage = function(pageName)
		RestorePage(pageName)
	end

	UpgradeMenu.ClearSelection = function()
		table.clear(Selection)
		if UpgradeInfo.Parent then
			ClearDetail()
		end
	end

	for Id, Itm in ClientDataStorage.Income_Item do
		local ItemBtn = Page01:FindFirstChild(Itm.Name)
		if ItemBtn then
			ItemBtn.tlName.Text = Itm.Name
			UpdateWeightBtnVisual(Itm, Page01, Id)
			if not ItemBtn:GetAttribute("HoverBound") then
				ItemBtn:SetAttribute("HoverBound", true)
				ConnectHoverScale(ItemBtn)
			end
			local itmconn
			itmconn = ItemBtn.Activated:Connect(function()
				ClickSound:Play()
				ShowTool(Id, true)
			end)
			table.insert(Connections, itmconn)
		end
	end

	for _, Stg in ClientDataStorage.Stage_Item do
		local StageBtn = Page03:FindFirstChild(Stg.Name)
		if StageBtn then
			local Id = Stg.ID
			StageBtn.tlName.Text = Stg.Name
			UpdateStageBtnVisual(Stg, Page03, Id)
			if not StageBtn:GetAttribute("HoverBound") then
				StageBtn:SetAttribute("HoverBound", true)
				ConnectHoverScale(StageBtn)
			end
			local stgconn
			stgconn = StageBtn.Activated:Connect(function()
				ClickSound:Play()
				ShowStage(Id, true)
			end)
			table.insert(Connections, stgconn)
		end
	end

	for Id, Dna in ClientDataStorage.Bag_Item do
		local DnaBtn = Page02:FindFirstChild(Dna.Name)
		if DnaBtn then
			DnaBtn.tlName.Text = Dna.Name
			UpdateDnaBtnVisual(Dna, Page02, Id)
			DnaBtn.Visible = true
			if not DnaBtn:GetAttribute("HoverBound") then
				DnaBtn:SetAttribute("HoverBound", true)
				ConnectHoverScale(DnaBtn)
			end
			local dnaconn
			dnaconn = DnaBtn.Activated:Connect(function()
				ClickSound:Play()
				ShowDna(Id, true)
			end)
			table.insert(Connections, dnaconn)
		end
	end

	local function UpdateTransform()
		for Id, Trans in TransformationList do
			local TransBtn = Page04:FindFirstChild(Id)
			if TransBtn then
				TransBtn.tlName.Text = Id
				TransBtn.Visible = true
				UpdateTransBtnVisual(Trans, Page04, Id)
				if not TransBtn:GetAttribute("HoverBound") then
					TransBtn:SetAttribute("HoverBound", true)
					ConnectHoverScale(TransBtn)
					local transconn
					transconn = TransBtn.Activated:Connect(function()
						ShowTransform(Id, true)
					end)
					table.insert(Connections, transconn)
				end
			end
		end
	end

	UpdateTransform()

	local function StartPassPurchase(itmType, id, key)
		if not key then
			PlayButtonError:Play(UpgradeInfo)
			return
		end
		local BuyText = Detail.BuyButton.BuyText
		PlayButtonError.ErrorTime = nil
		PlayButtonError.SavedTxt = nil
		PlayButtonError.SavedColor = nil
		Pending = { Type = itmType, Id = id, Pass = key }
		BuyText.Text = "Buying…"
		BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
		NativePurchase:FireServer(key)
	end

	local function EquipPendingItem(entry)
		if entry.Type == "Tool" then
			if ShopEvent:InvokeServer("Equip", "Tool", entry.Id) then
				PurchaseSound:Play()
			end
			RefreshWeights()
		elseif entry.Type == "Dna" then
			if ShopEvent:InvokeServer("Equip", "Dna", entry.Id) then
				PurchaseSound:Play()
			end
			RefreshDnas()
		end
		RefreshBuyButton()
	end

	local function BuyOrEquip()
		if not IsReady() then
			return
		end

		local ItmType = Detail.SelectedItem.Value
		local Id = Detail.SelectedItemNumber.Value
		local Str = Detail.SelectedItemStr.Value
		if ItmType == "" then
			return
		end

		ClickSound:Play()

		if ItmType == "Tool" then
			local data = ClientDataStorage.Income_Item[Id]
			if not data then
				return
			end
			if IsSpecial(data) then
				local key = PassKey(data)
				if not HasPass(key) then
					StartPassPurchase("Tool", Id, key)
					return
				end
			end
			if OwnsTool(Id) then
				if LocalData.Data.Equipments.CurrentItem == Id then
					UpdateBuyButton("Tool", UpgradeInfo, Id)
					return
				end
				if ShopEvent:InvokeServer("Equip", "Tool", Id) then
					RefreshWeights()
					UpdateBuyButton("Tool", UpgradeInfo, Id)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			elseif ToolUnlocked(Id) then
				if ShopEvent:InvokeServer("Purchase", "Tool", Id) then
					PurchaseSound:Play()
					RefreshWeights()
					UpdateBuyButton("Tool", UpgradeInfo, Id)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			else
				PlayButtonError:Play(UpgradeInfo)
			end
		elseif ItmType == "Dna" then
			local data = ClientDataStorage.Bag_Item[Id]
			if not data then
				return
			end
			if IsSpecial(data) then
				local key = PassKey(data)
				if not HasPass(key) then
					StartPassPurchase("Dna", Id, key)
					return
				end
			end
			if OwnsDna(Id) then
				local ownKey = DnaOwnKey(data, Id)
				if LocalData.Data.Equipments.CurrentDna == ownKey then
					UpdateBuyButton("Dna", UpgradeInfo, Id)
					return
				end
				if ShopEvent:InvokeServer("Equip", "Dna", Id) then
					RefreshDnas()
					UpdateBuyButton("Dna", UpgradeInfo, Id)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			elseif DnaUnlocked(Id) then
				if ShopEvent:InvokeServer("Purchase", "Dna", Id) then
					PurchaseSound:Play()
					RefreshDnas()
					UpdateBuyButton("Dna", UpgradeInfo, Id)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			else
				PlayButtonError:Play(UpgradeInfo)
			end
		elseif ItmType == "Stage" then
			local eq = LocalData.Data.Equipments
			if eq.BestStage >= Id then
				if eq.CurrentStage == Id then
					UpdateBuyButton("Stage", UpgradeInfo, Id)
					return
				end
				if ShopEvent:InvokeServer("Equip", "Stage", Id) then
					RefreshStages()
					UpdateBuyButton("Stage", UpgradeInfo, Id)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			else
				local rebornData = ClientDataStorage.Reborns[LocalData.Data.Stats.Reborns]
				local rebornStage = rebornData and rebornData.Stage or 0
				if Id == eq.BestStage + 1 or rebornStage + 1 >= Id then
					if ShopEvent:InvokeServer("Purchase", "Stage", Id) then
						PurchaseSound:Play()
						StagePurchaseSound:Play()
						RefreshStages()
						RefreshWeights()
						RefreshDnas()
						UpdateBuyButton("Stage", UpgradeInfo, Id)
					else
						PlayButtonError:Play(UpgradeInfo)
					end
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			end
		elseif ItmType == "Transformation" and Str ~= "" then
			if table.find(LocalData.Data.Equipments.OwnedTransformations, Str) then
				if ShopEvent:InvokeServer("Equip", "Transformation", Str) then
					local TransData = TransformationList[Str]
					if TransData then
						UpdateTransBtnVisual(TransData, Page04, Str)
					end
					UpdateBuyButton("Transform", UpgradeInfo, Str)
				else
					PlayButtonError:Play(UpgradeInfo)
				end
			else
				NativePurchase:FireServer(Str)
			end
		end
	end

	local buyconn
	buyconn = Detail.BuyButton.MouseButton1Click:Connect(BuyOrEquip)
	table.insert(Connections, buyconn)

	local transupdtconn
	transupdtconn = Events:WaitForChild("Transform"):WaitForChild("Update").OnClientEvent:Connect(function()
		UpdateTransform()
	end)
	table.insert(Connections, transupdtconn)

	local msgconn
	msgconn = MarketplaceEvents:WaitForChild("ClientMessage").OnClientEvent:Connect(function(tp, passName)
		if tp ~= "SuccessPurchase" then
			return
		end
		RefreshWeights()
		RefreshDnas()
		local entry = Pending
		if entry and (passName == nil or passName == entry.Pass) then
			Pending = nil
			EquipPendingItem(entry)
		else
			RefreshBuyButton()
		end
	end)
	table.insert(Connections, msgconn)

	local promptconn
	promptconn = MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
		if plr ~= LocalPlayer or wasPurchased then
			return
		end
		local entry = Pending
		if not entry then
			return
		end
		local passData = ClientDataStorage.GamePass[entry.Pass]
		if passData and passData.Id ~= gamePassId then
			return
		end
		Pending = nil
		RefreshBuyButton()
	end)
	table.insert(Connections, promptconn)

	local dataconn
	dataconn = MainRemote.OnClientEvent:Connect(function(tp, dt)
		if tp ~= "UpdateLocalData" then
			return
		end
		if type(dt) == "table" then
			LocalData.Data = dt
			LocalData.IsLoaded = true
		end
		RefreshWeights()
		RefreshDnas()
		RefreshStages()
		if not Pending then
			RefreshBuyButton()
		end
	end)
	table.insert(Connections, dataconn)

	RefreshWeights()
	RefreshDnas()
	RefreshStages()
end

function UpgradeMenu:Stop()
	for _, conn in Connections do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	Connections = {};
end

return UpgradeMenu;