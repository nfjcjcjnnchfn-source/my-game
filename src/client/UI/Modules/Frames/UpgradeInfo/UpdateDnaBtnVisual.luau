local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local SellectedId = "rbxassetid://3521387385"
local DefaultId = "rbxassetid://3702720695"
local DefaultHoverId = "rbxassetid://3702721305"
return function(DnaData, Page02, Id)
	if not DnaData then
		return
	end
	local DnaName = DnaData.Name
	local DnaBtn = Page02:FindFirstChild(DnaName)
	if DnaBtn then
		if Page02.Parent.Parent.Detail.SelectedItemNumber.Value == Id then
			DnaBtn.Image = SellectedId
			DnaBtn.HoverImage = DefaultHoverId
		else
			DnaBtn.Image = DefaultId
			DnaBtn.HoverImage = DefaultHoverId
		end
		if DnaName == "Apophis" then
			DnaBtn.LockImage.Visible = false
			DnaBtn.Currency.Visible = false
			DnaBtn.ItemImage.Visible = true
			DnaBtn.tlName.Visible = true
			DnaBtn.Interactable = true
			if LocalData.Data.Gamepasses["InfiniteSize"] then
				DnaBtn.tlPrice.Text = LocalData.Data.Equipments.CurrentDna == "Apophis" and "Equipped" or "Owned"
				DnaBtn.tlPrice.TextColor3 = LocalData.Data.Equipments.CurrentDna == "Apophis" and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				DnaBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
			else
				DnaBtn.tlPrice.Text = DnaData.Price
				DnaBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				DnaBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
			end
			return
		end
		if DnaData.VipItem then
			DnaBtn.LockImage.Visible = false
			DnaBtn.Currency.Visible = false
			DnaBtn.ItemImage.Visible = true
			DnaBtn.tlName.Visible = true
			if LocalData.Data.Gamepasses["VIP"] then
				DnaBtn.tlPrice.Text = LocalData.Data.Equipments.CurrentDna == Id and "Equipped" or "Owned"
				DnaBtn.tlPrice.TextColor3 = LocalData.Data.Equipments.CurrentDna == Id and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				DnaBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
				DnaBtn.VipTxt.Visible = false
			else
				DnaBtn.tlPrice.Text = DnaData.Price
				DnaBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				DnaBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
				DnaBtn.VipTxt.Visible = true
			end
		else
			if table.find(LocalData.Data.Equipments.OwnedDnas, Id) then
				DnaBtn.Currency.Visible = false
				DnaBtn.tlPrice.Text = LocalData.Data.Equipments.CurrentDna == Id and "Equipped" or "Owned"
				DnaBtn.tlPrice.TextColor3 = LocalData.Data.Equipments.CurrentDna == Id and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				DnaBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
			else
				DnaBtn.Currency.Visible = tonumber(DnaData.Price) and tonumber(DnaData.Price) > 0 or false
				DnaBtn.Currency.Position = UDim2.new(0.697, 0,0.858, 0)
				DnaBtn.tlPrice.Text = tonumber(DnaData.Price) and tonumber(DnaData.Price) > 0 and ClientDataStorage.AddComas(DnaData.Price) or tonumber(DnaData.Price) == 0 and "Free" or DnaData.Price
				DnaBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Right
				DnaBtn.tlPrice.Size = UDim2.new(0.587, 0,0.2, 0)
				DnaBtn.tlPrice.Position = UDim2.new(0.073, 0,0.86, 0)
			end
			local IsNextVIP = Id == 9
			local HasLast = LocalData.Data.Equipments.BestDna == 7
			local IsVisible = IsNextVIP and HasLast
			if (Id > LocalData.Data.Equipments.BestDna + 1) and not IsVisible and not (Id <= 9 and LocalData.Data.Gamepasses["VIP"]) then
				DnaBtn.LockImage.Visible = true
				DnaBtn.Interactable = false
				DnaBtn.tlPrice.Visible = false
				DnaBtn.ItemImage.Visible = false
				DnaBtn.tlName.Visible = false
				DnaBtn.Currency.Visible = false
			elseif not (Id > LocalData.Data.Equipments.BestDna + 1) or IsVisible or (Id <= 9 and LocalData.Data.Gamepasses["VIP"]) then
				DnaBtn.LockImage.Visible = false
				DnaBtn.Interactable = true
				DnaBtn.tlPrice.Visible = true
				DnaBtn.ItemImage.Visible = true
				DnaBtn.tlName.Visible = true
			end
		end
	end
end