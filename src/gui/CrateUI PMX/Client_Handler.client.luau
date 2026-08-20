repeat wait() until game.Players.LocalPlayer.Character

local LocalPlayer = game.Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Network = ReplicatedStorage:WaitForChild("Network")
local AssignEntity = Network:WaitForChild("AssignEntity")

local Parent = script.Parent
local Frame = Parent:WaitForChild("Frame")
local Buttons = Frame:WaitForChild("ButtonGroup"):WaitForChild("ButtonFrame"):WaitForChild("Buttons")
local Indexer = Frame.ButtonGroup.ButtonFrame:WaitForChild("Indexer")

local ScrollingFrame = Frame.BottomGroup.ScrollingFrame
local Template = Parent:WaitForChild("Template"):WaitForChild("ItemButton")

local EquipAccessory = Network:WaitForChild("EquipAccessory")
local EquipClothing = Network:WaitForChild("EquipClothing")
local Storage = Network:WaitForChild("Storage")

local currentCategory = "Weapon"

local function unequipCategoryAccessories(character)
	for _, child in pairs(character:GetChildren()) do
		if (child:IsA("Accessory") or child:IsA("Model")) and child:FindFirstChild("CategoryTag") then
			if child.CategoryTag.Value == currentCategory then
				child:Destroy()
			end
		end
	end
end

local function unequipClothing(character)
	for _, child in pairs(character:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") then
			child:Destroy()
		end
	end
end

local function equipAccessory(name)
	EquipAccessory:FireServer(name, currentCategory)
end

local function equipClothing(name)
	EquipClothing:FireServer(name)
end

local function populateItems()
	for _, v in ipairs(ScrollingFrame:GetChildren()) do
		if not v:IsA("UIGridLayout") then
			v:Destroy()
		end
	end

	local categoryFolder = Storage:FindFirstChild(currentCategory)
	if not categoryFolder then return end

	for _, item in ipairs(categoryFolder:GetChildren()) do
		local button = Template:Clone()
		button.Name = item.Name
		button.Text = item.Name
		button.Parent = ScrollingFrame
		button.Visible = true

		button.MouseButton1Click:Connect(function()
			local character = LocalPlayer.Character
			if not character then return end

			if currentCategory == "Clothing" then
				unequipClothing(character)
				equipClothing(item.Name)
			else
				unequipCategoryAccessories(character)
				equipAccessory(item.Name)
			end
		end)
	end
end

local function switchCategory(category, indexerPos)
	currentCategory = category
	TweenService:Create(Indexer, TweenInfo.new(0.4), {Position = indexerPos}):Play()
	populateItems()
end

Buttons.WeaponButton.MouseButton1Click:Connect(function()
	switchCategory("Weapon", UDim2.new(0, 0, 1, -1))
end)
Buttons.UtilitiesButton.MouseButton1Click:Connect(function()
	switchCategory("Utilities", UDim2.new(0, 116, 1, -1))
end)
Buttons.ClothingButton.MouseButton1Click:Connect(function()
	switchCategory("Clothing", UDim2.new(0, 232, 1, -1))
end)
Buttons.VestButton.MouseButton1Click:Connect(function()
	switchCategory("Vest", UDim2.new(0, 348, 1, -1))
end)
Buttons.HelmetButton.MouseButton1Click:Connect(function()
	switchCategory("Helmet", UDim2.new(0, 464, 1, -1))
end)

AssignEntity.OnClientEvent:Connect(function(action)
	if action == "Open" then
		Parent.Enabled = true
		populateItems()
	elseif action == "Close" then
		Parent.Enabled = false
	end
end)

Frame.TitleGroup.Logo.MouseButton1Click:Connect(function()
	AssignEntity:FireServer("Close")
end)
