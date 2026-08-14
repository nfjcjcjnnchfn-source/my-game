local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")

local RebornShop = require(Public:WaitForChild("RebornShop"))
local LoadItem = require(script:WaitForChild("LoadItem"))
local RemoveAll = require(script:WaitForChild("RemoveAll"))
local UpdateInfo = require(script.Parent:WaitForChild("UpdateInfo"))
local SellectedItem = require(script.Parent:WaitForChild("SellcetedItem"))

local SavedConns = {};

return function (Container: ScrollingFrame)
	RemoveAll(Container)
	if #SavedConns > 0 then
		for _, conn in SavedConns do
			conn:Disconnect()
		end
		SavedConns = {}
	end
	
	local Template = Container:WaitForChild("Template")
	Template.Visible = false
	
	for Id, ItemData in RebornShop do
		local New_Item = LoadItem(Template, ItemData, Id)
		local CurrentItmTween = nil
		local EnterConn
		EnterConn = New_Item.MouseEnter:Connect(function()
			if CurrentItmTween then
				CurrentItmTween:Cancel()
				CurrentItmTween = nil
			end
			CurrentItmTween = TweenService:Create(
				New_Item.Data.Img,
				TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
				{Position = UDim2.new(0, 0,0, 0), Size = UDim2.new(0.3, 0,1.5, 0)}
			)
			CurrentItmTween:Play()
		end)
		local LeaveConn
		LeaveConn = New_Item.MouseLeave:Connect(function()
			if CurrentItmTween then
				CurrentItmTween:Cancel()
				CurrentItmTween = nil
			end
			CurrentItmTween = TweenService:Create(
				New_Item.Data.Img,
				TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
				{Position = UDim2.new(0, 0, 0.129, 0), Size = UDim2.new(0.26, 0,1.403, 0)}
			)
			CurrentItmTween:Play()
		end)
		local ActivateConn = New_Item.Activated:Connect(function()
			ClickSound:Play()
			if CurrentItmTween then
				CurrentItmTween:Cancel()
				CurrentItmTween = nil
			end
			New_Item.Data.Img.Position = UDim2.new(0, 0, 0.129, 0)
			New_Item.Data.Img.Size = UDim2.new(0.26, 0,1.403, 0)
			SellectedItem.Itm = ItemData.ItmTitle
			UpdateInfo(Container.Parent.Parent:FindFirstChild("Info"), ItemData)
		end)
		table.insert(SavedConns, EnterConn)
		table.insert(SavedConns, LeaveConn)
		table.insert(SavedConns, ActivateConn)
	end
	
	if SellectedItem.Itm then
		for Id, ItemData in RebornShop do
			if ItemData.ItmTitle ~= SellectedItem.Itm then
				continue
			end
			UpdateInfo(Container.Parent.Parent:FindFirstChild("Info"), ItemData)
		end
	end
end