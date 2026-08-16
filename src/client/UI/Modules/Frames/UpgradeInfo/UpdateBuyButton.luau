local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Public = Shared:WaitForChild("Public")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Transf = require(Public:WaitForChild("Transformations"))

return function(itm_type, UpgradeInfo, Id)
	if itm_type == "Tool" then
		if Id == 11 then
			local IsOwned = LocalData.Data.Gamepasses["VIP"]
			if IsOwned then
				if LocalData.Data.Equipments.CurrentItem == Id then
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
				else
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
				end
			else
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			end
		else
			local IsOwned = table.find(LocalData.Data.Equipments.ItemsOwned, Id)
			if IsOwned then
				if LocalData.Data.Equipments.CurrentItem == Id then
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
				else
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
				end
			else
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			end
		end
	elseif itm_type == "Stage" then
		local IsOwned = LocalData.Data.Equipments.BestStage >= Id
		if IsOwned then
			if LocalData.Data.Equipments.CurrentStage == Id then
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
			else
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
			end
		else
			UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
			UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
		end
	elseif itm_type == "Dna" then
		if Id == #ClientDataStorage.Bag_Item then
			local IsOwned = LocalData.Data.Gamepasses["InfiniteSize"]
			if IsOwned then
				if LocalData.Data.Equipments.CurrentDna == "Apophis" then
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
				else
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
				end
			else
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			end
			return
		end
		if Id == 8 then
			local IsOwned = LocalData.Data.Gamepasses["VIP"]
			if IsOwned then
				if LocalData.Data.Equipments.CurrentDna == Id then
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
				else
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
				end
			else
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			end
		else
			local IsOwned = table.find(LocalData.Data.Equipments.OwnedDnas, Id)
			if IsOwned then
				if LocalData.Data.Equipments.CurrentDna == Id then
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
				else
					UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
					UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
				end
			else
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			end
		end
	elseif itm_type == "Transform" then
		local IsOwned = table.find(LocalData.Data.Equipments.OwnedTransformations, Id)
		local Equipped = LocalData.Data.Equipments.EquippedTransformation == Id
		if IsOwned then
			if Equipped then
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equipped"
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
			else
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Equip"
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Equip
			end
		else
			if Transf[Id].ProductID then
				UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				UpgradeInfo.Detail.BuyButton.BuyText.Text = "Buy Now"
			else
				UpgradeInfo.Detail.BuyButton.Visible = false
			end
		end
	end
end