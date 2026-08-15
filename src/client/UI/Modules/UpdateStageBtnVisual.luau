local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local SELECTED = "rbxassetid://3521387385"
local DEFAULT = "rbxassetid://3702720695"
local HOVER = "rbxassetid://3702721305"

local function rebornStage()
	local data = ClientDataStorage.Reborns[LocalData.Data.Stats.Reborns]
	if data and type(data.Stage) == "number" then
		return data.Stage
	end
	return 0
end

return function(StageData, Page03, StageId)
	if not StageData or type(StageId) ~= "number" then
		return
	end

	local button = Page03:FindFirstChild(StageData.Name)
	if not button then
		return
	end

	local equipments = LocalData.Data.Equipments
	local best = equipments.BestStage
	local current = equipments.CurrentStage
	local unlocked = rebornStage()
	local detail = Page03.Parent.Parent.Detail

	local selected = detail.SelectedItem.Value == "Stage" and detail.SelectedItemNumber.Value == StageId
	button.Image = selected and SELECTED or DEFAULT
	button.HoverImage = HOVER

	local price = button.tlPrice
	local owned = StageId <= best
	local buyable = (StageId == best + 1) or (StageId <= unlocked)

	if owned then
		button.LockImage.Visible = false
		button.Interactable = true
		button.tlName.Visible = true
		button.ItemImage.Visible = true
		button.Currency.Visible = false
		price.Visible = true
		price.TextXAlignment = Enum.TextXAlignment.Center
		price.Size = UDim2.new(1, 0, 0.2, 0)
		price.Position = UDim2.new(0, 0, 0.86, 0)
		if StageId == current then
			price.Text = "Equipped"
			price.TextColor3 = ClientDataStorage.GuiBtnColor.Equipped
		else
			price.Text = "Owned"
			price.TextColor3 = ClientDataStorage.GuiBtnColor.Owned
		end
	elseif buyable then
		button.LockImage.Visible = false
		button.Interactable = true
		button.tlName.Visible = true
		button.ItemImage.Visible = true
		button.Currency.Visible = true
		price.Visible = true
		price.TextXAlignment = Enum.TextXAlignment.Right
		price.Size = UDim2.new(0.587, 0, 0.2, 0)
		price.Position = UDim2.new(0.073, 0, 0.86, 0)
		price.Text = StageData.Price > 0 and ClientDataStorage.AddComas(StageData.Price) or "Free"
		price.TextColor3 = ClientDataStorage.GuiBtnColor.BuyNow
	else
		button.LockImage.Visible = true
		button.Interactable = false
		button.tlName.Visible = false
		button.ItemImage.Visible = false
		button.Currency.Visible = false
		price.Visible = false
	end
end