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

local function OwnKey(data, id)
	if data.GamePassItem then
		return data.Name
	end
	return id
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

return function(DnaData, Page02, Id)
	if not DnaData or not LocalData.Data or not LocalData.Data.Equipments then
		return
	end

	local DnaBtn = Page02:FindFirstChild(DnaData.Name)
	if not DnaBtn then
		return
	end

	local Equipments = LocalData.Data.Equipments
	local Gamepasses = LocalData.Data.Gamepasses or {}

	if Page02.Parent.Parent.Detail.SelectedItemNumber.Value == Id and Page02.Parent.Parent.Detail.SelectedItem.Value == "Dna" then
		DnaBtn.Image = SellectedId
		DnaBtn.HoverImage = DefaultHoverId
	else
		DnaBtn.Image = DefaultId
		DnaBtn.HoverImage = DefaultHoverId
	end

	if IsSpecial(DnaData) then
		local key = PassKey(DnaData)
		local ownKey = OwnKey(DnaData, Id)
		local Owned = key ~= nil and Gamepasses[key] == true
		local VipTxt = DnaBtn:FindFirstChild("VipTxt")

		DnaBtn.LockImage.Visible = false
		DnaBtn.Currency.Visible = false
		DnaBtn.ItemImage.Visible = true
		DnaBtn.tlName.Visible = true
		DnaBtn.tlPrice.Visible = true
		DnaBtn.Interactable = true
		DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
		DnaBtn.tlPrice.Size = UDim2.new(1, 0, 0.2, 0)
		DnaBtn.tlPrice.Position = UDim2.new(0, 0, 0.86, 0)

		if Owned then
			local Equipped = Equipments.CurrentDna == ownKey
			DnaBtn.tlPrice.Text = Equipped and "Equipped" or "Owned"
			DnaBtn.tlPrice.TextColor3 = Equipped and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
			if VipTxt then
				VipTxt.Visible = false
			end
		else
			DnaBtn.tlPrice.Text = DnaData.Price
			DnaBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
			if VipTxt then
				VipTxt.Visible = true
			end
		end
		return
	end

	local Bag = ClientDataStorage.Bag_Item
	local BestDna = BestCoinId(Bag, Equipments.BestDna, Equipments.OwnedDnas)
	local Owned = table.find(Equipments.OwnedDnas, Id) ~= nil
	local Unlocked = CoinRank(Bag, Id) <= CoinRank(Bag, BestDna) + 1

	if Owned then
		local Equipped = Equipments.CurrentDna == Id
		DnaBtn.Currency.Visible = false
		DnaBtn.tlPrice.Text = Equipped and "Equipped" or "Owned"
		DnaBtn.tlPrice.TextColor3 = Equipped and ClientDataStorage.GuiBtnColor.Equipped or ClientDataStorage.GuiBtnColor.Owned
		DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Center
		DnaBtn.tlPrice.Size = UDim2.new(1, 0, 0.2, 0)
		DnaBtn.tlPrice.Position = UDim2.new(0, 0, 0.86, 0)
	else
		DnaBtn.Currency.Visible = tonumber(DnaData.Price) and tonumber(DnaData.Price) > 0 or false
		DnaBtn.Currency.Position = UDim2.new(0.697, 0, 0.858, 0)
		DnaBtn.tlPrice.Text = tonumber(DnaData.Price) and tonumber(DnaData.Price) > 0 and ClientDataStorage.AddComas(DnaData.Price) or tonumber(DnaData.Price) == 0 and "Free" or DnaData.Price
		DnaBtn.tlPrice.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
		DnaBtn.tlPrice.TextXAlignment = Enum.TextXAlignment.Right
		DnaBtn.tlPrice.Size = UDim2.new(0.587, 0, 0.2, 0)
		DnaBtn.tlPrice.Position = UDim2.new(0.073, 0, 0.86, 0)
	end

	if Unlocked then
		DnaBtn.LockImage.Visible = false
		DnaBtn.Interactable = true
		DnaBtn.tlPrice.Visible = true
		DnaBtn.ItemImage.Visible = true
		DnaBtn.tlName.Visible = true
	else
		DnaBtn.LockImage.Visible = true
		DnaBtn.Interactable = false
		DnaBtn.tlPrice.Visible = false
		DnaBtn.ItemImage.Visible = false
		DnaBtn.tlName.Visible = false
		DnaBtn.Currency.Visible = false
	end
end