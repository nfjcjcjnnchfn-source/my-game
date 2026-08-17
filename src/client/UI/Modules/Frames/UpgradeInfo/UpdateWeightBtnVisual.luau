local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local SellectedId = "rbxassetid://3521387385"
local DefaultId = "rbxassetid://3702720695"
local DefaultHoverId = "rbxassetid://3702721305"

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

return function(ItmData, Page01, Id)
	if not ItmData or not LocalData.Data or not LocalData.Data.Equipments then
		return
	end

	local ItemBtn = Page01:FindFirstChild(ItmData.Name)
	if not ItemBtn then
		return
	end

	local Equipments = LocalData.Data.Equipments
	local Gamepasses = LocalData.Data.Gamepasses or {}

	if Page01.Parent.Parent.Detail.SelectedItemNumber.Value == Id and Page01.Parent.Parent.Detail.SelectedItem.Value == "Tool" then
		ItemBtn.Image = SellectedId
		ItemBtn.HoverImage = DefaultHoverId
	else
		ItemBtn.Image = DefaultId
		ItemBtn.HoverImage = DefaultHoverId
	end

	if IsSpecial(ItmData) then
		local key = PassKey(ItmData)
		local Owned = key ~= nil and Gamepasses[key] == true
		local VipTxt = ItemBtn:FindFirstChild("VipTxt")

		ItemBtn.LockImage.Visible = false
		ItemBtn.Currency.Visible = false
		ItemBtn.ItemImage.Visible = true
		ItemBtn.tlName.Visible = true
		ItemBtn.tlPrice.Visible = true
		ItemBtn.Interactable = true
		ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
		ItemBtn.tlPrice.Size = UDim2.new(1, 0, 0.2, 0)
		ItemBtn.tlPrice.Position = UDim2.new(0, 0, 0.86, 0)

		if Owned then
			local Equipped = Equipments.CurrentItem == Id
			ItemBtn.tlPrice.Text = Equipped and "Equipped" or "Owned"
			ItemBtn.tlPrice.TextColor3 = Equipped and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
			if VipTxt then
				VipTxt.Visible = false
			end
		else
			ItemBtn.tlPrice.Text = ItmData.Price
			ItemBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
			if VipTxt then
				VipTxt.Visible = true
			end
		end
		return
	end

	local Items = ClientDataStorage.Income_Item
	local BestItem = BestCoinId(Items, Equipments.BestItem, Equipments.ItemsOwned)
	local Owned = table.find(Equipments.ItemsOwned, Id) ~= nil
	local Unlocked = CoinRank(Items, Id) <= CoinRank(Items, BestItem) + 1

	if Owned then
		local Equipped = Equipments.CurrentItem == Id
		ItemBtn.Currency.Visible = false
		ItemBtn.tlPrice.Text = Equipped and "Equipped" or "Owned"
		ItemBtn.tlPrice.TextColor3 = Equipped and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
		ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
		ItemBtn.tlPrice.Size = UDim2.new(1, 0, 0.2, 0)
		ItemBtn.tlPrice.Position = UDim2.new(0, 0, 0.86, 0)
	else
		ItemBtn.Currency.Visible = tonumber(ItmData.Price) and tonumber(ItmData.Price) > 0 or false
		ItemBtn.Currency.Position = UDim2.new(0.697, 0, 0.858, 0)
		ItemBtn.tlPrice.Text = tonumber(ItmData.Price) and tonumber(ItmData.Price) > 0 and ClientDataStorage.AddComas(ItmData.Price) or tonumber(ItmData.Price) == 0 and "Free" or ItmData.Price
		ItemBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
		ItemBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Right
		ItemBtn.tlPrice.Size = UDim2.new(0.587, 0, 0.2, 0)
		ItemBtn.tlPrice.Position = UDim2.new(0.073, 0, 0.86, 0)
	end

	if Unlocked then
		ItemBtn.LockImage.Visible = false
		ItemBtn.Interactable = true
		ItemBtn.tlPrice.Visible = true
		ItemBtn.ItemImage.Visible = true
		ItemBtn.tlName.Visible = true
	else
		ItemBtn.LockImage.Visible = true
		ItemBtn.Interactable = false
		ItemBtn.tlPrice.Visible = false
		ItemBtn.ItemImage.Visible = false
		ItemBtn.tlName.Visible = false
		ItemBtn.Currency.Visible = false
	end
end