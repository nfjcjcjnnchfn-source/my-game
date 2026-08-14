local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Utils = Shared:WaitForChild("Utils")
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local GetTransformPrice = require(Utils:WaitForChild("GetTransformPrice"))
local SellectedId = "rbxassetid://3521387385"
local DefaultId = "rbxassetid://3702720695"
local DefaultHoverId = "rbxassetid://3702721305"
return function(TransformData, Page04, TransformId)
	local TransBtn = Page04:FindFirstChild(TransformId)
	if TransBtn then
		local IsOwned = table.find(LocalData.Data.Equipments.OwnedTransformations, TransformId)
		local IsEquipped = LocalData.Data.Equipments.EquippedTransformation == TransformId
		if Page04.Parent.Parent.Detail.SelectedItemStr.Value == TransformId then
			TransBtn.Image = SellectedId
			TransBtn.HoverImage = DefaultHoverId
		else
			TransBtn.Image = DefaultId
			TransBtn.HoverImage = DefaultHoverId
		end
		TransBtn.LockImage.Visible = false
		TransBtn.Interactable = true
		TransBtn.tlName.Visible = true
		TransBtn.tlPrice.Visible = true
		TransBtn.Currency.Visible = false
		TransBtn.ItemImage.Visible = true
		if not IsOwned then
			local Trans_Price = GetTransformPrice(TransformData)
			if Trans_Price then
				TransBtn.tlPrice.Text = Trans_Price
			else
				TransBtn.tlPrice.Visible = false
			end
		elseif IsOwned then
			if IsEquipped then
				TransBtn.tlPrice.Text = "Equipped"
				TransBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
			else
				TransBtn.tlPrice.Text = "Owned"
				TransBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.Owned
			end
		end
	end
end