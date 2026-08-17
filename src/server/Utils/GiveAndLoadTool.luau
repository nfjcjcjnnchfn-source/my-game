local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local ClientDataStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local HpAndDmgUtils = Utils:WaitForChild("HealthAndDamage")
local DATA = ServerScriptService:WaitForChild("Data")

local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorageMdl = require(ClientDataStorage:WaitForChild("ClientDataStorage_Module"))
local ResizePlr = require(Utils:WaitForChild("ResizePlr"))
local GetMaxDamage = require(HpAndDmgUtils:WaitForChild("GetMaxDamage"))
local GetMaxHealths = require(HpAndDmgUtils:WaitForChild("GetMaxHealths"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))
local Config = require(Public:WaitForChild("Configuration"))
local TransformDataList = require(Public:WaitForChild("Transformations"))
local BoostSystem = require(ServerScriptService:WaitForChild("Game"):WaitForChild("BoostSystem"))
local RebornShopData = require(Public:WaitForChild("RebornShop"))

local Items = ServerStorage:WaitForChild("Items")
local Weights = Items:WaitForChild("Weights")

local StatsSyncModule = ServerScriptService:WaitForChild("Game"):WaitForChild("Players"):WaitForChild("StatsSync")
local StatsSync = nil

local ADMIN_MUSCLE_ATTRIBUTE = "AdminMuscleMultiplier"

local ToolsConns = {}
local LastClickTime = {}

local function PushStats(plr: Player)
	if not StatsSync then
		local ok, result = pcall(require, StatsSyncModule)
		if ok then
			StatsSync = result
		end
	end
	if StatsSync and StatsSync.Push then
		pcall(StatsSync.Push, plr)
	end
end

local function IsReady(plr: Player)
	return plr:GetAttribute("DataLoaded") == true
end

local function GetAdminMultiplier(plr: Player): number
	local value = tonumber(plr:GetAttribute(ADMIN_MUSCLE_ATTRIBUTE))
	if not value or value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	return value
end

local function HasTool(plr : Player, ToolId : number)
	local PlrData = DataManager:GetPlayerData(plr)
	if PlrData then
		if table.find(PlrData.Equipments.ItemsOwned, ToolId) then
			return true
		end
	end
	return false
end

local function GetCooldown(UserData)
	if UserData.Gamepasses["FastLifter"] then
		return 0.455
	end
	return 0.98
end

local function ConnWeightForPlr(plr : Player, weight : Tool)
	if ToolsConns[plr.UserId] then
		ToolsConns[plr.UserId]:Disconnect()
	end

	ToolsConns[plr.UserId] = weight.Activated:Connect(function()
		if weight.Parent == plr.Backpack then
			return
		end

		if not IsReady(plr) then
			return
		end

		if not plr.Character or not plr.Character:FindFirstChild("Humanoid")
			or plr.Character.Humanoid.Health <= 0 then
			return
		end

		local UserData = DataManager:GetPlayerData(plr)
		if not UserData then
			return
		end

		local cd = GetCooldown(UserData)

		local now = os.clock()
		local lastClick = LastClickTime[plr.UserId] or 0
		if now - lastClick < cd then
			return
		end

		LastClickTime[plr.UserId] = now

		local old_str = UserData.Stats.CurrentMuscle or 0
		local EquippedTool = UserData.Equipments.CurrentItem
		local EquippedDna = UserData.Equipments.CurrentDna
		local CurrentStage = UserData.Equipments.CurrentStage

		if EquippedDna == "Apophis" then
			EquippedDna = #ClientDataStorageMdl.Bag_Item
		end

		local EquippedToolData = ClientDataStorageMdl.Income_Item[EquippedTool]
		local EquippedDnaData = ClientDataStorageMdl.Bag_Item[EquippedDna]
		local StageItemData = ClientDataStorageMdl.Stage_Item[CurrentStage + 1]

		if EquippedToolData and EquippedDnaData and StageItemData then
			local DnaBag = EquippedDnaData.Capacity
			local ToolIncome = EquippedToolData.MuscleGain
			local StageBoost = StageItemData.Multiplier
			local AnotherBoosts = Config.Boosts.Muscle
			local TransformTotalBoost = 1

			for _, TransformId in UserData.Equipments.OwnedTransformations do
				local transform_data = TransformDataList[TransformId]
				if transform_data and transform_data.BoostingType == "Gain" then
					TransformTotalBoost = TransformTotalBoost + transform_data.Multiplier
				end
			end

			if UserData.Equipments.RebornShopData["More Power"] then
				if UserData.Equipments.RebornShopData["More Power"] > 1 then
					for _, RebornItemData in RebornShopData do
						if RebornItemData.ItmTitle == "More Power" then
							AnotherBoosts = AnotherBoosts * RebornItemData.Levels[UserData.Equipments.RebornShopData["More Power"]-1].Boost
						end
					end
				elseif UserData.Equipments.RebornShopData["More Power"] == 1 then
					for _, RebornItemData in RebornShopData do
						if RebornItemData.ItmTitle == "More Power" then
							AnotherBoosts = AnotherBoosts * RebornItemData.Boost
						end
					end
				end
			end

			for _, BoostData in UserData.Boosts do
				if BoostData.BoostType == "MoreLift" then
					AnotherBoosts *= 1 + (BoostData.Boost / 100)
				end
			end

			AnotherBoosts = AnotherBoosts * TransformTotalBoost
			AnotherBoosts = AnotherBoosts * StageBoost

			if UserData.Gamepasses["DoubleStrength"] then
				AnotherBoosts = AnotherBoosts * 2
			end

			if UserData.Gamepasses["VIP"] then
				AnotherBoosts = AnotherBoosts * 1.5
			end

			local current_reborn = UserData.Stats.Reborns or 0
			if current_reborn > 0 then
				local rbrn_data = ClientDataStorageMdl.Reborns[current_reborn]
				if rbrn_data then
					AnotherBoosts = AnotherBoosts * rbrn_data.MuscleBoost
				end
			end

			local current_super_reborn = UserData.Stats.SuperRebirths or 0
			if current_super_reborn > 0 then
				local sr_data = ClientDataStorageMdl.SuperRebirths[current_super_reborn]
				if sr_data then
					AnotherBoosts = AnotherBoosts * sr_data.MuscleBoost
				end
			end

			AnotherBoosts = AnotherBoosts * GetAdminMultiplier(plr)

			local Income = ToolIncome * AnotherBoosts

			local Applied = false
			local NewMuscle = 0
			local SizeTarget = 0
			local NewHealth = nil
			local NewDamage = nil

			DataManager:UpdatePlayerData(plr, function(dt)
				if dt.Stats.CurrentMuscle + Income > DnaBag then
					local Range = DnaBag - dt.Stats.CurrentMuscle
					if Range > 0 then
						dt.Stats.CurrentMuscle = DnaBag
						dt.Stats.TotalMuscle = dt.Stats.TotalMuscle + Range
					end
				else
					dt.Stats.CurrentMuscle = dt.Stats.CurrentMuscle + Income
					dt.Stats.TotalMuscle = dt.Stats.TotalMuscle + Income
				end

				NewMuscle = dt.Stats.CurrentMuscle

				if dt.Settings.Conceal then
					SizeTarget = dt.Settings.ConcealPower
				else
					SizeTarget = dt.Stats.CurrentMuscle
				end

				NewHealth = GetMaxHealths(dt)
				NewDamage = GetMaxDamage(dt)
				Applied = true
			end)

			if not Applied then
				return
			end

			plr:SetAttribute("Damage", NewDamage)
			plr:SetAttribute("MaxHealth", NewHealth)

			local hp_data = HealthsData[plr.UserId]
			if hp_data then
				local sett_max = old_str == 0 or hp_data._health == hp_data._max_health
				hp_data._max_health = NewHealth
				if sett_max then
					hp_data._health = NewHealth
				end
				hp_data:Update()
			end

			Remote:FireClient(plr, "UpdateBar", "Muscle", NewMuscle)

			PushStats(plr)

			ResizePlr(plr, SizeTarget)
		end
	end)
end

return function(plr : Player, ToolId : number)
	local success, result = pcall(function()
		if HasTool(plr, ToolId) then
			local ToolStr = ClientDataStorageMdl.Income_Item[ToolId].Name
			local ToolItm = Weights:FindFirstChild(ToolStr)
			if ToolItm then
				local ToolClone = ToolItm:Clone()
				ToolClone.Parent = plr.Backpack
				ConnWeightForPlr(plr, ToolClone)
				return true
			end
		end
		return false
	end)
	return success and result or false
end