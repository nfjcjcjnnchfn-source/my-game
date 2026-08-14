local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local LocalData = require(Client:WaitForChild("LocalData"))

return function(Template: Frame, ItemData, ItemOrder: number)
	local New_Item = Template:Clone()
	local CurrentItemDataInPlr = LocalData.Data.Equipments.RebornShopData[ItemData.ItmTitle]
	local CurrentItemLevel = 0
	local CurrentItemMaxLevel = 1
	if ItemData.Levels then
		CurrentItemMaxLevel = #ItemData.Levels + 1
	end
	if CurrentItemDataInPlr then
		CurrentItemLevel = CurrentItemDataInPlr
	end
	if CurrentItemMaxLevel > 1 and CurrentItemLevel < CurrentItemMaxLevel then
		if CurrentItemLevel <= 0 then
			New_Item:WaitForChild("Data"):WaitForChild("Price").Text = ItemData.StarterPrice .. " Points"
		else
			New_Item:WaitForChild("Data"):WaitForChild("Price").Text = ItemData.Levels[CurrentItemLevel].Price .. " Points"
		end
		New_Item:WaitForChild("FullyUpgrade").Visible = false
	elseif CurrentItemMaxLevel > 1 and CurrentItemLevel >= CurrentItemMaxLevel then
		New_Item.Data.Price.Text = "MAX LEVEL"
		New_Item.FullyUpgrade.Visible = true
	elseif CurrentItemMaxLevel <= 1 then
		New_Item.Data.Price.Text = ItemData.StarterPrice .. " Points"
		if CurrentItemLevel == 1 then
			New_Item.FullyUpgrade.Visible = true
		else
			New_Item.FullyUpgrade.Visible = false
		end
	end
	New_Item.Parent = Template.Parent
	New_Item.Name = ItemData.ItmTitle
	New_Item.Data.Title.Text = ItemData.ItmTitle
	New_Item.Data.Img.Image = ItemData.ItemImg
	New_Item.LayoutOrder = ItemOrder
	if CurrentItemMaxLevel > 1 then
		if CurrentItemLevel == 1 then
			New_Item.Data.Title.Text = ItemData.ItmTitle .. " (X" .. ItemData.Boost .. ")"
		elseif CurrentItemLevel > 1 then
			New_Item.Data.Title.Text = ItemData.ItmTitle .. " (X" .. ItemData.Levels[CurrentItemLevel-1].Boost .. ")"
		elseif CurrentItemLevel == 0 then
			New_Item.Data.Title.Text = ItemData.ItmTitle .. " (X1)"
		end
	end
	New_Item.Visible = true
	return New_Item
end