local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local LocalData = require(Client:WaitForChild("LocalData"))

return function (InfoFrame: ImageLabel, ItemData: {any})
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
			InfoFrame.Points.Text = ItemData.StarterPrice .. " Points"
		else
			InfoFrame.Points.Text = ItemData.Levels[CurrentItemLevel].Price .. " Points"
		end
		InfoFrame.BuyButton.Visible = true
	elseif CurrentItemMaxLevel > 1 and CurrentItemLevel >= CurrentItemMaxLevel then
		InfoFrame.Points.Text = "MAX LEVEL"
		InfoFrame.BuyButton.Visible = false
	elseif CurrentItemMaxLevel <= 1 and CurrentItemLevel <= 0 then
		InfoFrame.Points.Text = ItemData.StarterPrice .. " Points"
		InfoFrame.BuyButton.Visible = true
	elseif CurrentItemMaxLevel <= 1 and CurrentItemLevel > 0 then
		InfoFrame.Points.Text = "MAX LEVEL"
		InfoFrame.BuyButton.Visible = false
	end
	InfoFrame.Title.Text = ItemData.ItmTitle
	InfoFrame.Desc.Text = ItemData.Description
	InfoFrame.Info.Image = ItemData.ItemImg
	
	if CurrentItemMaxLevel > 1 then
		if CurrentItemLevel == 1 then
			InfoFrame.Title.Text = ItemData.ItmTitle .. " (X" .. ItemData.Boost .. ")"
		elseif CurrentItemLevel > 1 then
			InfoFrame.Title.Text = ItemData.ItmTitle .. " (X" .. ItemData.Levels[CurrentItemLevel-1].Boost .. ")"
		elseif CurrentItemLevel == 0 then
			InfoFrame.Title.Text = ItemData.ItmTitle .. " (X1)"
		end
	end
end