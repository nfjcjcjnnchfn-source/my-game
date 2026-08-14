local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local SellectedId = "rbxassetid://3521387385"
local DefaultId = "rbxassetid://3702720695"
local DefaultHoverId = "rbxassetid://3702721305"
return function(ItmData, Page01, Id)
	local ToolName = ItmData.Name
	local ItemBtn = Page01:FindFirstChild(ToolName)
	if ItemBtn then
		if Page01.Parent.Parent.Detail.SelectedItemNumber.Value == Id then
			ItemBtn.Image = SellectedId
			ItemBtn.HoverImage = DefaultHoverId
		else
			ItemBtn.Image = DefaultId
			ItemBtn.HoverImage = DefaultHoverId
		end
		if ItmData.VipItem then
			ItemBtn.LockImage.Visible = false
			ItemBtn.Currency.Visible = false
			ItemBtn.ItemImage.Visible = true
			ItemBtn.tlName.Visible = true
			if LocalData.Data.Gamepasses["VIP"] then
				ItemBtn.tlPrice.Text = LocalData.Data.Equipments.CurrentItem == Id and "Equipped" or "Owned"
				ItemBtn.tlPrice.TextColor3 = LocalData.Data.Equipments.CurrentItem == Id and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
				ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				ItemBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				ItemBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
				ItemBtn.VipTxt.Visible = false
			else
				ItemBtn.tlPrice.Text = ItmData.Price
				ItemBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				ItemBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				ItemBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
				ItemBtn.VipTxt.Visible = true
			end
		else
			if table.find(LocalData.Data.Equipments.ItemsOwned, Id) then
				ItemBtn.Currency.Visible = false
				ItemBtn.tlPrice.Text = LocalData.Data.Equipments.CurrentItem == Id and "Equipped" or "Owned"
				ItemBtn.tlPrice.TextColor3 = LocalData.Data.Equipments.CurrentItem == Id and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
				ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
				ItemBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
				ItemBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
			else
				ItemBtn.Currency.Visible = tonumber(ItmData.Price) and tonumber(ItmData.Price) > 0 or false
				ItemBtn.Currency.Position = UDim2.new(0.697, 0,0.858, 0)
				ItemBtn.tlPrice.Text = tonumber(ItmData.Price) and tonumber(ItmData.Price) > 0 and ClientDataStorage.AddComas(ItmData.Price) or tonumber(ItmData.Price) == 0 and "Free" or ItmData.Price
				ItemBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
				ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Right
				ItemBtn.tlPrice.Size = UDim2.new(0.587, 0,0.2, 0)
				ItemBtn.tlPrice.Position = UDim2.new(0.073, 0,0.86, 0)
			end
			local IsNextVIP = Id == 12
			local HasLast = (LocalData.Data.Equipments.BestItem == 10) or (Id <= 12 and LocalData.Data.Gamepasses["VIP"])
			local IsVisible = IsNextVIP and HasLast
			if (Id > LocalData.Data.Equipments.BestItem + 1) and not IsVisible and not (Id <= 12 and LocalData.Data.Gamepasses["VIP"]) then
				ItemBtn.LockImage.Visible = true
				ItemBtn.Interactable = false
				ItemBtn.tlPrice.Visible = false
				ItemBtn.ItemImage.Visible = false
				ItemBtn.tlName.Visible = false
				ItemBtn.Currency.Visible = false
			elseif not (Id > LocalData.Data.Equipments.BestItem + 1) or IsVisible or (Id <= 12 and LocalData.Data.Gamepasses["VIP"]) then
				ItemBtn.LockImage.Visible = false
				ItemBtn.Interactable = true
				ItemBtn.tlPrice.Visible = true
				ItemBtn.ItemImage.Visible = true
				ItemBtn.tlName.Visible = true
			end
		end
	end
end