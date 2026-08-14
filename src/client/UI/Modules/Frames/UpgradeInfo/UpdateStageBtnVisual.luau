local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local SellectedId = "rbxassetid://3521387385"
local DefaultId = "rbxassetid://3702720695"
local DefaultHoverId = "rbxassetid://3702721305"

return function(StageData, Page03, StageId)
	local StageTitle = StageData.Name
	local StageBtn = Page03:FindFirstChild(StageTitle)
	if StageBtn then
		local BestStage = LocalData.Data.Equipments.BestStage
		local CurrentStage = LocalData.Data.Equipments.CurrentStage
		local IsRebornStage = ClientDataStorage.Reborns[LocalData.Data.Stats.Reborns].Stage + 1
		local Detail = Page03.Parent.Parent.Detail

		for _, btn in pairs(Page03:GetChildren()) do
			if btn:IsA("ImageButton") then
				btn.Image = DefaultId
				btn.HoverImage = DefaultHoverId
			end
		end

		if Detail.SelectedItemNumber.Value == StageId and Detail.SelectedItem.Value == "Stage" then
			StageBtn.Image = SellectedId
			StageBtn.HoverImage = DefaultHoverId
		end

		if StageId > BestStage + 1 and StageId > IsRebornStage then
			StageBtn.LockImage.Visible = true
			StageBtn.Interactable = false
			StageBtn.tlName.Visible = false
			StageBtn.tlPrice.Visible = false
			StageBtn.Currency.Visible = false
			StageBtn.ItemImage.Visible = false
		elseif StageId <= BestStage then
			StageBtn.LockImage.Visible = false
			StageBtn.Interactable = true
			StageBtn.tlName.Visible = true
			StageBtn.tlPrice.Visible = true
			StageBtn.ItemImage.Visible = true
			StageBtn.Currency.Visible = false
			StageBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
			StageBtn.tlPrice.Size = UDim2.new(1, 0,0.2, 0)
			StageBtn.tlPrice.Position = UDim2.new(0, 0,0.86, 0)
			if StageId == CurrentStage then
				StageBtn.tlPrice.Text = "Equipped"
				StageBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
			else
				StageBtn.tlPrice.Text = "Owned"
				StageBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.Owned
			end
		elseif StageId == BestStage + 1 or StageId <= IsRebornStage then
			StageBtn.LockImage.Visible = false
			StageBtn.Interactable = true
			StageBtn.tlName.Visible = true
			StageBtn.tlPrice.Visible = true
			StageBtn.ItemImage.Visible = true
			StageBtn.Currency.Visible = true
			StageBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Right
			StageBtn.tlPrice.Size = UDim2.new(0.587, 0,0.2, 0)
			StageBtn.tlPrice.Position = UDim2.new(0.073, 0,0.86, 0)
			local Price = StageData.Price > 0 and ClientDataStorage.AddComas(StageData.Price) or 'Free'
			StageBtn.tlPrice.Text = Price
			StageBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
		end
	end
end