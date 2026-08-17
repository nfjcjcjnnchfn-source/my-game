local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local UIS = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Tool = script.Parent

local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Public = Shared:WaitForChild("Public")

local HoldTrack = script:WaitForChild("Idle")
local LiftTrack = script:WaitForChild("Lift")
local HoldAnim = Humanoid:LoadAnimation(HoldTrack)
local LiftAnim = Humanoid:LoadAnimation(LiftTrack)

local CreateXpFunc = require(Client:WaitForChild("createXpGuiFunc"))
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorageModule = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Config = require(Public:WaitForChild("Configuration"))
local RebornShopData = require(Public:WaitForChild("RebornShop"))
local TransformDataList = require(Public:WaitForChild("Transformations"))

local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local ADMIN_MUSCLE_ATTRIBUTE = "AdminMuscleMultiplier"

local db = false
local cd = 1

local LastClick = nil
local AfkClick = nil

if not LocalData.IsLoaded then
	repeat
		task.wait(.1)
	until LocalData.IsLoaded
end

Tool.Equipped:Connect(function()
	SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("EquipItemSuccess_Sound"):Play()
	HoldAnim:Play()
end)

Tool.Unequipped:Connect(function()
	HoldAnim:Stop()
	LiftAnim:Stop()
end)

local function GetAdminMultiplier()
	local value = tonumber(LocalPlayer:GetAttribute(ADMIN_MUSCLE_ATTRIBUTE))
	if not value or value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	return value
end

local function GetPowers()
	local CurrentItem = LocalData.Data.Equipments.CurrentItem
	local CurrentStage = LocalData.Data.Equipments.CurrentStage
	local AnotherBoosts = Config.Boosts.Muscle
	local ToolData = ClientDataStorageModule.Income_Item[CurrentItem]
	local StageData = ClientDataStorageModule.Stage_Item[CurrentStage + 1]
	local ToolIncome = ToolData.MuscleGain
	local StageBoost = StageData.Multiplier
	if LocalData.Data.Equipments.CurrentDna ~= "Apophis" then
		local DnaData = ClientDataStorageModule.Bag_Item[LocalData.Data.Equipments.CurrentDna] or {Capacity = 0}
		if LocalData.Data.Stats.CurrentMuscle >= DnaData.Capacity then
			return 0
		end
	end
	local TransformTotalBoost = 1

	for _, TransformId in LocalData.Data.Equipments.OwnedTransformations do
		local transform_data = TransformDataList[TransformId]
		if transform_data and transform_data.BoostingType == "Gain" then
			TransformTotalBoost += transform_data.Multiplier
		end
	end

	if LocalData.Data.Equipments.RebornShopData["More Power"] then
		if LocalData.Data.Equipments.RebornShopData["More Power"] > 1 then
			for _, RebornItemData in RebornShopData do
				if RebornItemData.ItmTitle == "More Power" then
					AnotherBoosts *= RebornItemData.Levels[LocalData.Data.Equipments.RebornShopData["More Power"]-1].Boost
				end
			end
		elseif LocalData.Data.Equipments.RebornShopData["More Power"] == 1 then
			for _, RebornItemData in RebornShopData do
				if RebornItemData.ItmTitle == "More Power" then
					AnotherBoosts *= RebornItemData.Boost
				end
			end
		end
	end

	AnotherBoosts *= TransformTotalBoost
	if LocalData.Data.Gamepasses["DoubleStrength"] then
		AnotherBoosts *= 2
	end

	for _, BoostData in LocalData.Data.Boosts do
		if BoostData.BoostType == "MoreLift" then
			AnotherBoosts *= 1 + (BoostData.Boost / 100)
		end
	end

	if LocalData.Data.Gamepasses["VIP"] then
		AnotherBoosts = AnotherBoosts * 1.5
	end

	local current_reborn = LocalData.Data.Stats.Reborns
	if current_reborn > 0 then
		local rbrn_data = ClientDataStorageModule.Reborns[current_reborn]
		if rbrn_data then
			AnotherBoosts *= rbrn_data.MuscleBoost
		end
	end
	local current_super_reborn = LocalData.Data.Stats.SuperRebirths
	if current_super_reborn > 0 then
		local sr_data = ClientDataStorageModule.SuperRebirths[current_super_reborn]
		if sr_data then
			AnotherBoosts *= sr_data.MuscleBoost
		end
	end
	AnotherBoosts *= StageBoost
	AnotherBoosts *= GetAdminMultiplier()
	return ToolIncome * AnotherBoosts
end

local function UpdateCd()
	local HasFastLifter = LocalData.Data.Gamepasses["FastLifter"]
	if HasFastLifter then
		cd = 0.475
	else
		cd = 1
	end
end

local function GetAuto()
	if (LocalData.Data.AutoclickerEnabled and LocalPlayer:GetAttribute("HasAutoClicker")) or (not UIS.KeyboardEnabled or UIS.TouchEnabled) then
		return false
	end

	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		if not AfkClick then
			AfkClick = os.time()
		end
		AfkClick = os.time()
		return false
	end

	if tick() - (LastClick or 0) < 0.15 then
		if not AfkClick then
			AfkClick = os.time()
		end
		if AfkClick and os.time() - AfkClick > 5 then
			return true
		end
	end

	return false
end

Tool.Activated:Connect(function()
	LastClick = tick()
	if not LocalPlayer or not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		or LocalPlayer.Character:FindFirstChildOfClass("Humanoid").Health <= 0 then
		return
	end
	local HasAutoClicker = GetAuto()
	if HasAutoClicker then
		MainRemote:FireServer("AutoClickerInjected")
	end
	if not db then
		db = true
		local Powered = GetPowers()
		UpdateCd()
		if Powered == 0 then
			LocalPlayer.PlayerGui:WaitForChild("Main_Gui"):WaitForChild("TeleportSell_Frame").Visible = true
			if LocalData.Data.Gamepasses["InfiniteSize"] then
				LocalPlayer.PlayerGui:WaitForChild("Main_Gui"):WaitForChild("TeleportSell_Frame"):WaitForChild("GamePass").Visible = false
			else
				LocalPlayer.PlayerGui:WaitForChild("Main_Gui"):WaitForChild("TeleportSell_Frame"):WaitForChild("GamePass").Visible = true
			end
			db = false
			return
		end
		LiftAnim:Play()
		LiftAnim:AdjustSpeed(1/cd)
		CreateXpFunc("Muscle", Powered)
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("WeightLifting_Sound"):Play()
		task.wait(cd)
		db = false
	end
end)

UIS.InputEnded:Connect(function(input : InputObject, gpce)
	if gpce then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		AfkClick = os.time()
	end
end)