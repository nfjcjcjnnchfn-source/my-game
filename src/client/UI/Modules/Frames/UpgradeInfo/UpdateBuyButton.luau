local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Public = Shared:WaitForChild("Public")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Transf = require(Public:WaitForChild("Transformations"))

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

local function DnaOwnKey(data, id)
	if data.GamePassItem then
		return data.Name
	end
	return id
end

local function SetState(BuyText, state)
	if state == "Equipped" then
		BuyText.Text = "Equipped"
		BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
	elseif state == "Equip" then
		BuyText.Text = "Equip"
		BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
	else
		BuyText.Text = "Buy Now"
		BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
	end
end

return function(itm_type, UpgradeInfo, Id)
	if not LocalData.Data or not LocalData.Data.Equipments then
		return
	end

	local BuyButton = UpgradeInfo.Detail.BuyButton
	local BuyText = BuyButton.BuyText
	local Equipments = LocalData.Data.Equipments
	local Gamepasses = LocalData.Data.Gamepasses or {}

	if itm_type == "Tool" then
		local data = ClientDataStorage.Income_Item[Id]
		if not data then
			return
		end
		BuyButton.Visible = true
		local Owned
		if IsSpecial(data) then
			local key = PassKey(data)
			Owned = key ~= nil and Gamepasses[key] == true
		else
			Owned = table.find(Equipments.ItemsOwned, Id) ~= nil
		end
		if Owned then
			SetState(BuyText, Equipments.CurrentItem == Id and "Equipped" or "Equip")
		else
			SetState(BuyText, "BuyNow")
		end
	elseif itm_type == "Dna" then
		local data = ClientDataStorage.Bag_Item[Id]
		if not data then
			return
		end
		BuyButton.Visible = true
		local ownKey = DnaOwnKey(data, Id)
		local Owned
		if IsSpecial(data) then
			local key = PassKey(data)
			Owned = key ~= nil and Gamepasses[key] == true
		else
			Owned = table.find(Equipments.OwnedDnas, ownKey) ~= nil
		end
		if Owned then
			SetState(BuyText, Equipments.CurrentDna == ownKey and "Equipped" or "Equip")
		else
			SetState(BuyText, "BuyNow")
		end
	elseif itm_type == "Stage" then
		BuyButton.Visible = true
		if Equipments.BestStage >= Id then
			SetState(BuyText, Equipments.CurrentStage == Id and "Equipped" or "Equip")
		else
			SetState(BuyText, "BuyNow")
		end
	elseif itm_type == "Transform" then
		local Owned = table.find(Equipments.OwnedTransformations, Id) ~= nil
		if Owned then
			BuyButton.Visible = true
			SetState(BuyText, Equipments.EquippedTransformation == Id and "Equipped" or "Equip")
		elseif Transf[Id] and Transf[Id].ProductID then
			BuyButton.Visible = true
			SetState(BuyText, "BuyNow")
		else
			BuyButton.Visible = false
		end
	end
end