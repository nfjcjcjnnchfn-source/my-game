local Players = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")

local Bars = {};

local LocalPlayer = Players.LocalPlayer

local Detectors = workspace:WaitForChild("SellShop")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Shop = Detectors:WaitForChild("Mark02"):WaitForChild("Detector")
local Sell = Detectors:WaitForChild("Mark01"):WaitForChild("Detector")
local RemoteFunc = ReplicatedStorage:WaitForChild("RemoteFunction")

local ShopEnterConn
local SellEnterConn
local ShopLeaveConn
local SellLeaveConn

local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
local UpgradeMenuFrame = MainGui:WaitForChild("UpgradeMenu_Frame")

local CreateXpFunc = require(Client:WaitForChild("createXpGuiFunc"))
local LocalData = require(Client:WaitForChild("LocalData"))

local ShopOpened = false
local OnSell = false

local function IsHRPInDetector(detector, character)
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local hrpPosition = hrp.Position
	local detectorCFrame = detector.CFrame
	local detectorSize = detector.Size

	local localPos = detectorCFrame:PointToObjectSpace(hrpPosition)

	local yzDistanceMag = Vector2.new(localPos.Y, localPos.Z).Magnitude
	local detectorSizeYHalf = detectorSize.Y * 0.5
	local xDistance = localPos.X

	local isInRange
	if math.abs(xDistance) < detectorSize.X * 0.5 then
		isInRange = yzDistanceMag < detectorSizeYHalf
	else
		isInRange = false
	end

	return isInRange
end

local function CheckIfReallyLeft(detector, callback)
	task.wait(0.1)

	local character = LocalPlayer.Character
	if not character then 
		callback(true)
		return 
	end

	local isInRange = IsHRPInDetector(detector, character)
	callback(not isInRange)
end

function Bars:Init()
	MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	UpgradeMenuFrame = MainGui:WaitForChild("UpgradeMenu_Frame")
	RemoteFunc:InvokeServer("StopSell")

	ShopEnterConn = Shop.Touched:Connect(function(prt : BasePart)
		local character = LocalPlayer.Character
		if not character then return end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		if prt == hrp and not ShopOpened then
			ShopOpened = true
			UpgradeMenuFrame.Visible = true
			RemoteFunc:InvokeServer("EnterSell")

			if character then
				for _, tool in ipairs(character:GetChildren()) do
					if tool:IsA("Tool") then
						tool.Parent = LocalPlayer.Backpack
					end
				end
			end

			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			Lighting:WaitForChild("Blur").Enabled = true
		end
	end)

	ShopLeaveConn = Shop.TouchEnded:Connect(function(prt : BasePart)
		local character = LocalPlayer.Character
		if not character then return end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		if prt == hrp and ShopOpened then
			CheckIfReallyLeft(Shop, function(reallyLeft)
				if reallyLeft and ShopOpened then
					ShopOpened = false
					RemoteFunc:InvokeServer("StopSell")
					UpgradeMenuFrame.Visible = false
					MainGui:FindFirstChild("UpgradeInfo_Frame").Visible = false
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
					Lighting:WaitForChild("Blur").Enabled = false
				end
			end)
		end
	end)

	SellEnterConn = Sell.Touched:Connect(function(prt : BasePart)
		local character = LocalPlayer.Character
		if not character then return end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		if prt == hrp and not OnSell then
			OnSell = true
			RemoteFunc:InvokeServer("EnterSell")
			if LocalData.Data.Settings.CanSellMuscle then
				local SellResult = RemoteFunc:InvokeServer("SellMuscle")
				if SellResult then
					SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("SellMuscle_Sound"):Play()
					CreateXpFunc("Coins", SellResult)
				end
			else
				MainGui:FindFirstChild("SellMuscleInSettingsIsOffText").Visible = true
			end
		end
	end)

	SellLeaveConn = Sell.TouchEnded:Connect(function(prt : BasePart)
		local character = LocalPlayer.Character
		if not character then return end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		if prt == hrp and OnSell then
			CheckIfReallyLeft(Sell, function(reallyLeft)
				if reallyLeft and OnSell then
					OnSell = false
					MainGui:FindFirstChild("SellMuscleInSettingsIsOffText").Visible = false
					RemoteFunc:InvokeServer("StopSell")
				end
			end)
		end
	end)
end

function Bars:Stop()
	if ShopEnterConn then
		ShopEnterConn:Disconnect()
		ShopEnterConn = nil
	end
	if ShopLeaveConn then
		ShopLeaveConn:Disconnect()
		ShopLeaveConn = nil
	end
	if SellEnterConn then
		SellEnterConn:Disconnect()
		SellEnterConn = nil
	end
	if SellLeaveConn then
		SellLeaveConn:Disconnect()
		SellLeaveConn = nil
	end
	MainGui = nil
	UpgradeMenuFrame = nil
	ShopOpened = false
	OnSell = false
end

return Bars;