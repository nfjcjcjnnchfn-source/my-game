local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Network = {};

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local Misc = ServerScriptService:WaitForChild("Misc")
local ForHuntUtils = Utils:WaitForChild("ForHunt")
local Remotes = ReplicatedStorage:WaitForChild("Events")
local ToolsUtils = Utils:WaitForChild("Tools")
local StageUtils = Utils:WaitForChild("Stages")
local Events = ReplicatedStorage:WaitForChild("Events")
local HuntEvents = Events:WaitForChild("Hunt")
local DnaUtils = Utils:WaitForChild("Dna")
local RebornUtils = Utils:WaitForChild("Reborns")
local SuperRebirthUtils = Utils:WaitForChild("SuperRebirths")
local TransformUtils = Utils:WaitForChild("Transformation")

local DataManager = require(Services:WaitForChild("DataManager"))
local ResizePlr = require(Utils:WaitForChild("ResizePlr"))
local StatsSync = require(script.Parent:WaitForChild("Players"):WaitForChild("StatsSync"))

local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")
local RemoteFunction = ReplicatedStorage:WaitForChild("RemoteFunction")
local ShopRemote = Remotes:WaitForChild("Shop")
local AutoFunc = Events:WaitForChild("Auto")
local HuntRequest = HuntEvents:WaitForChild("Request")
local SettingsEvents = Events:WaitForChild("Settings")
local RebornEvents = Events:WaitForChild("Reborns")
local DATA = ServerScriptService:WaitForChild("Data")
local F2PEvents = Events:WaitForChild("F2P")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local SavedCharacters = ServerStorage:WaitForChild("SavedCharacters")
local ShopRebornEvent = RebornEvents:WaitForChild("Shop")

local EquipFunc = require(ToolsUtils:WaitForChild("EquipTool"))
local PurchaseWeightFunc = require(ToolsUtils:WaitForChild("PurchaseTool"))
local EquipStageFunc = require(StageUtils:WaitForChild("EquipStage"))
local PurchaseStageFunc = require(StageUtils:WaitForChild("PurchaseStage"))
local ClientDataStorage_Module = require(ReplicatedStorage:WaitForChild("ClientModuleStorage"):WaitForChild("ClientDataStorage_Module"))
local HuntPlayerByUserName = require(ForHuntUtils:WaitForChild("HuntPlayerByUserName"))
local PurchaseDna = require(DnaUtils:WaitForChild("PurchaseDna"))
local EquipDna = require(DnaUtils:WaitForChild("EquipDna"))
local EquipTransformFunc = require(TransformUtils:WaitForChild("EquipTransformFunc"))
local PurchaseReborn = require(RebornUtils:WaitForChild("PurchaseNext"))
local PurchaseSuperReborn = require(SuperRebirthUtils:WaitForChild("PurchaseNext"))
local HealthsData = require(DATA:WaitForChild("HealthsData"))
local GetMaxDamage = require(Utils:WaitForChild("HealthAndDamage"):WaitForChild("GetMaxDamage"))
local Config = require(Public:WaitForChild("Configuration"))
local TransformModule = require(TransformUtils:WaitForChild("Transform"))
local TransformToRigModule = require(TransformUtils:WaitForChild("TransformToRig"))
local BoostSystem = require(ServerScriptService:WaitForChild("Game"):WaitForChild("BoostSystem"))
local RebornShopData = require(Public:WaitForChild("RebornShop"))
local ReedemCode = require(Misc:WaitForChild("ReedemCode"))
local GrantGamepass = require(Utils:WaitForChild("Marketplace"):WaitForChild("GrantGamepass"))

local ADMIN_COIN_ATTRIBUTE = "AdminCoinMultiplier"

local WarinngNow = {};
local NetworkSpammers = {};
local SafePlrs = {};

local function WaitForData(plr: Player, timeout: number?)
	local deadline = os.clock() + (timeout or 3)
	while plr:IsDescendantOf(Players) do
		if plr:GetAttribute("DataLoaded") == true and DataManager:GetPlayerData(plr) then
			return true
		end
		if os.clock() >= deadline then
			return false
		end
		task.wait(0.05)
	end
	return false
end

local function GetAdminMultiplier(plr: Player, attribute: string): number
	local value = tonumber(plr:GetAttribute(attribute))
	if not value or value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	return value
end

local function ApplySize(plr: Player, size: number, speed: number?)
	local Character = plr.Character
	if not Character then
		return
	end

	local Humanoid = Character:FindFirstChildOfClass("Humanoid")
	if not Humanoid then
		return
	end

	ResizePlr(plr, size)

	if speed then
		Humanoid.WalkSpeed = speed
	end
end

local function SellMuscle(plr : Player)
	if not WaitForData(plr) then
		return false
	end

	local SellResult = false
	local NewCoins = nil
	local NewMaxHealth = nil
	local NewDamage = nil

	DataManager:UpdatePlayerData(plr, function(dt)
		if dt.Stats.CurrentMuscle <= 0 then
			return
		end

		local AdminCoinBoost = GetAdminMultiplier(plr, ADMIN_COIN_ATTRIBUTE)

		local TotalBoost = 1 * Config.Boosts.Coins * AdminCoinBoost
		if dt.Gamepasses["DoubleCoin"] then
			TotalBoost *= 2
		end

		local current_reborn = dt.Stats.Reborns
		if current_reborn > 0 then
			local rbrn_data = ClientDataStorage_Module.Reborns[current_reborn]
			if rbrn_data then
				TotalBoost *= rbrn_data.CoinBoost
			end
		end

		local current_super_reborn = dt.Stats.SuperRebirths
		if current_super_reborn > 0 then
			local sr_data = ClientDataStorage_Module.SuperRebirths[current_super_reborn]
			if sr_data then
				TotalBoost *= sr_data.CoinBoost
			end
		end

		if dt.Equipments.RebornShopData["More Coins"] then
			if dt.Equipments.RebornShopData["More Coins"] > 1 then
				for _, RebornItemData in RebornShopData do
					if RebornItemData.ItmTitle == "More Coins" then
						TotalBoost *= RebornItemData.Levels[dt.Equipments.RebornShopData["More Coins"]-1].Boost
					end
				end
			elseif dt.Equipments.RebornShopData["More Coins"] == 1 then
				for _, RebornItemData in RebornShopData do
					if RebornItemData.ItmTitle == "More Coins" then
						TotalBoost *= RebornItemData.Boost
					end
				end
			end
		end

		local Selling = dt.Stats.CurrentMuscle * TotalBoost
		dt.Stats.Coins += Selling
		dt.Stats.CurrentMuscle = 0

		SellResult = Selling
		NewCoins = dt.Stats.Coins

		local StageData = ClientDataStorage_Module.Stage_Item[dt.Equipments.CurrentStage + 1]
		if StageData then
			NewMaxHealth = (100 * StageData.Multiplier) * (dt.Gamepasses["DoubleHealth"] and 2 or 1)
			NewDamage = GetMaxDamage(dt)
		end
	end)

	if not SellResult then
		return false
	end

	if NewMaxHealth then
		plr:SetAttribute("MaxHealth", NewMaxHealth)
		plr:SetAttribute("Damage", NewDamage)

		local hp_data = HealthsData[plr.UserId]
		if hp_data then
			hp_data._max_health = NewMaxHealth
			hp_data._health = NewMaxHealth
			hp_data:Update()
		end
	end

	ApplySize(plr, 0)

	RemoteEvent:FireClient(plr, "UpdateBar", "Coins", NewCoins)
	RemoteEvent:FireClient(plr, "UpdateBar", "Muscle", 0)

	StatsSync.Push(plr)

	return SellResult
end

local function SpawnSafe(Char: Model, plr)

	local PlrHpData = HealthsData[plr.UserId]
	if PlrHpData then
		PlrHpData._god_mode = true
	end

	local existing = Char:FindFirstChildOfClass("ForceField")
	if existing then
		existing:Destroy()
	end

	local ff = Instance.new("ForceField")
	ff.Parent = Char
	return ff
end

function EnterSell(Plr: Player)
	local SellShop = workspace:FindFirstChild("SellShop")
	if not SellShop then return false end
	local Mark = SellShop:FindFirstChild("Mark01")
	if not Mark then return false end
	local SellModel = Mark:FindFirstChild("Detector")
	if not SellModel then return false end

	local ovrlp = OverlapParams.new()
	ovrlp.FilterType = Enum.RaycastFilterType.Exclude
	ovrlp.FilterDescendantsInstances = {Plr.Character}

	local PartsIn = workspace:GetPartsInPart(SellModel, ovrlp)
	if #PartsIn > 0 then
		if SafePlrs[Plr.UserId] then
			if Plr.Character then
				SpawnSafe(Plr.Character, Plr)
			end
			return true
		end
		SafePlrs[Plr.UserId] = true
		if Plr.Character then
			SpawnSafe(Plr.Character, Plr)
		end
	end
	return true
end

function StopSell(Plr: Player)

	local PlrHpData = HealthsData[Plr.UserId]
	if PlrHpData then
		PlrHpData._god_mode = false
	end

	if SafePlrs[Plr.UserId] then
		SafePlrs[Plr.UserId] = nil
		if Plr.Character then
			local ff = Plr.Character:FindFirstChildOfClass("ForceField")
			if ff then
				ff:Destroy()
			end
		end
	end
	return true
end

local function AutoClickerInjected(plr : Player)
	if WarinngNow[plr.UserId] then
		return
	end
	WarinngNow[plr.UserId] = true
	task.delay(3, function()
		WarinngNow[plr.UserId] = nil
	end)

	DataManager:UpdatePlayerData(plr, function(dt)
		dt.Warns += 1
		local CurrentWarns = dt.Warns
		if CurrentWarns == 2 then
			dt.BanData.BanTime = os.time() + 86400
			dt.BanData.BanReason = "Auto Clicker Script."
		elseif CurrentWarns == 3 then
			dt.BanData.BanTime = os.time() + 604800
			dt.BanData.BanReason = "Auto Clicker Script."
		elseif CurrentWarns == 4 then
			dt.BanData.BanTime = -1
			dt.BanData.BanReason = "Auto Clicker Script."
		end
	end)

	local dt = DataManager:GetPlayerData(plr)
	local CurrentWarns = dt and dt.Warns or 0
	plr:Kick("Auto Clicker Detected! Your warns: " .. CurrentWarns .. ". If you recive 2 warns you got banned for 1 day. 3 - week. 4 - permanently.")
end

local function ChangeConceal(plr : Player)
	if not WaitForData(plr) then
		return false
	end

	local Result = false
	local TargetSize = nil
	local TargetSpeed = nil

	DataManager:UpdatePlayerData(plr, function(dt)
		if not plr.Character or not dt.Gamepasses["ConcealPower"] then
			return
		end

		dt.Settings.Conceal = not dt.Settings.Conceal
		Result = dt.Settings.Conceal

		local CurrentStageData = ClientDataStorage_Module.Stage_Item[dt.Equipments.CurrentStage + 1]
		local CurrentSpeed = CurrentStageData and CurrentStageData.WalkSpeed or 16
		if dt.Gamepasses["FastRunner"] then
			CurrentSpeed *= 2
		end

		if Result then
			TargetSize = dt.Settings.ConcealPower
			TargetSpeed = dt.Settings.ConcealSpeed
		else
			TargetSize = dt.Stats.CurrentMuscle
			TargetSpeed = CurrentSpeed
		end
	end)

	if TargetSize ~= nil then
		ApplySize(plr, TargetSize, TargetSpeed)
		StatsSync.Push(plr)
	end

	return Result
end

function Network:Init()
	RemoteFunction.OnServerInvoke = function(Plr : Player, Tp : string, ...)
		if Tp == "SellMuscle" then
			return SellMuscle(Plr)
		elseif Tp == "ChangeConceal" then
			return ChangeConceal(Plr)
		elseif Tp == "EnterSell" then
			return EnterSell(Plr)
		elseif Tp == "StopSell" then
			return StopSell(Plr)
		end
	end

	AutoFunc.OnServerInvoke = function(plr : Player)
		if plr:GetAttribute("HasAutoClicker") then
			local Result = false
			DataManager:UpdatePlayerData(plr, function(dt)
				dt.AutoclickerEnabled = not dt.AutoclickerEnabled
				Result = dt.AutoclickerEnabled
			end)
			return Result
		else
			return false
		end
	end

	ShopRemote.OnServerInvoke = function(Plr : Player, InteractType : string, ItemType : string, ItemId : number)
		if not WaitForData(Plr) then
			return false
		end

		if InteractType == "Equip" then
			if ItemType == "Tool" then
				return EquipFunc(Plr, ItemId)
			elseif ItemType == "Stage" then
				return EquipStageFunc(Plr, ItemId)
			elseif ItemType == "Dna" then
				return EquipDna(Plr, ItemId)
			elseif ItemType == "Transformation" then
				return EquipTransformFunc(Plr, ItemId)
			end
		elseif InteractType == "Purchase" then
			if ItemType == "Tool" then
				local PurchaseResult = PurchaseWeightFunc(Plr, ItemId)
				if not PurchaseResult then
					return false
				end
				return EquipFunc(Plr, ItemId)
			elseif ItemType == "Stage" then
				local PurchaseResult = PurchaseStageFunc(Plr, ItemId)
				if not PurchaseResult then
					return false
				end
				return EquipStageFunc(Plr, ItemId)
			elseif ItemType == "Dna" then
				local PurchaseResult = PurchaseDna(Plr, ItemId)
				if not PurchaseResult then
					return false
				end
				return EquipDna(Plr, ItemId)
			end
		end
		return false
	end

	SettingsEvents.Switch.OnServerInvoke = function(Plr: Player, Setting: string, data)
		if data[2] ~= nil or not data[1] then
			DataManager:UpdatePlayerData(Plr, function(dt)
				dt.Warns += 1
				local CurrentWarns = dt.Warns
				if CurrentWarns == 2 then
					dt.BanData.BanTime = os.time() + 86400
					dt.BanData.BanReason = "Remote exploit."
				elseif CurrentWarns == 3 then
					dt.BanData.BanTime = os.time() + 604800
					dt.BanData.BanReason = "Remote exploit."
				elseif CurrentWarns == 4 then
					dt.BanData.BanTime = -1
					dt.BanData.BanReason = "Remote exploit."
				end
			end)
			Plr:Kick("Remote exploit injected.")
			return
		end

		if not WaitForData(Plr) then
			return false
		end

		if not data[3] then
			local res = false
			DataManager:UpdatePlayerData(Plr, function(dt)
				dt.Settings[Setting] = not dt.Settings[Setting]
				res = dt.Settings[Setting]
			end)

			if Setting == "Sfx" then
				SettingsEvents.SFX:FireClient(Plr, res)
			elseif Setting == "Music" then
				SettingsEvents.MUSIC:FireClient(Plr, res)
			elseif Setting == "HidePlayer" then
				SettingsEvents.HDRM:FireClient(Plr, res)
			elseif Setting == "hidemyweight" then
				SettingsEvents.hideself:FireClient(Plr, res)
			elseif Setting == "hideotherweight" then
				SettingsEvents.hideother:FireClient(Plr, res)
			end

			return res
		else
			local RevealSize = nil
			local RevealSpeed = nil

			DataManager:UpdatePlayerData(Plr, function(dt)
				if Setting == "MuscleReveal" then
					local max_reveal_size = dt.Stats.CurrentMuscle
					local reveal = data[3]
					if data[3] > max_reveal_size then
						reveal = max_reveal_size
					end
					dt.Settings.ConcealPower = reveal
				elseif Setting == "SpeedReveal" then
					local max_reveal_speed = 16
					local reveal = data[3]
					local CurrentStage = dt.Equipments.CurrentStage + 1
					local StageData = ClientDataStorage_Module.Stage_Item[CurrentStage]
					if StageData then
						max_reveal_speed = StageData.WalkSpeed
					end
					if dt.Gamepasses["FastRunner"] then
						max_reveal_speed *= 2
					end
					if data[3] > max_reveal_speed then
						reveal = max_reveal_speed
					end
					dt.Settings.ConcealSpeed = reveal
				end

				if dt.Settings.Conceal then
					RevealSize = dt.Settings.ConcealPower
					RevealSpeed = dt.Settings.ConcealSpeed
				end
			end)

			if RevealSize ~= nil then
				ApplySize(Plr, RevealSize, RevealSpeed)
				StatsSync.Push(Plr)
			end

			return true
		end
	end

	F2PEvents:WaitForChild("Purchase").OnServerInvoke = function(plr, gp)
		if type(gp) ~= "string" then
			return false
		end

		local gp_data = ClientDataStorage_Module.GamePass[gp]
		if not gp_data or not gp_data.GoldPrice then
			return false
		end

		if not WaitForData(plr) then
			return false
		end

		local result = false
		DataManager:UpdatePlayerData(plr, function(dt)
			if dt.Gamepasses[gp] then
				return
			end
			if dt.Stats.Gold < gp_data.GoldPrice then
				return
			end
			dt.Stats.Gold -= gp_data.GoldPrice
			GrantGamepass.Seed(dt, gp)
			result = true
		end)

		if result then
			local fresh = DataManager:GetPlayerData(plr)
			if fresh then
				F2PEvents:WaitForChild("Update"):FireClient(plr, fresh.Stats.Gold)
				GrantGamepass.Notify(plr, fresh, gp)
			end
		end

		return result
	end

	RebornEvents:FindFirstChild("_").OnServerInvoke = function(Plr)
		if not WaitForData(Plr) then
			return false
		end
		return PurchaseReborn(Plr)
	end

	local SuperRebirthEvents = Events:WaitForChild("SuperRebirths")
	SuperRebirthEvents:FindFirstChild("_").OnServerInvoke = function(Plr)
		if not WaitForData(Plr) then
			return false
		end
		return PurchaseSuperReborn(Plr)
	end

	HuntRequest.OnServerInvoke = function(Plr: Player, Target: string)
		if Target ~= "" then
			local UserData = DataManager:GetPlayerData(Plr)
			if UserData then
				if UserData.Gamepasses["Hunter"] then
					local scs, err = HuntPlayerByUserName(Plr, Target)
					return scs, err
				else
					return false, "You don't have the hunter gamepass."
				end
			else
				return false, "Failed to get your data."
			end
		end
		return false, "Unkown Player."
	end

	RemoteEvent.OnServerEvent:Connect(function(plr : Player, Tp : string)
		if Tp == "AutoClickerInjected" then
			AutoClickerInjected(plr)
		else
			if not NetworkSpammers[plr.UserId] then
				NetworkSpammers[plr.UserId] = 0
				task.delay(.1, function()
					if NetworkSpammers[plr.UserId] then
						NetworkSpammers[plr.UserId] -= 1
					end
				end)
			else
				if NetworkSpammers[plr.UserId] >= 6 then
					return
				end
			end
			NetworkSpammers[plr.UserId] += 1
		end
	end)

	Players.PlayerRemoving:Connect(function(plr)
		NetworkSpammers[plr.UserId] = nil
		WarinngNow[plr.UserId] = nil
		SafePlrs[plr.UserId] = nil
	end)

	Remotes:WaitForChild("Codes"):WaitForChild("Reedem").OnServerInvoke = function(plr, code)
		if not WaitForData(plr) then
			return false
		end
		return ReedemCode(plr, code)
	end

	Remotes:WaitForChild("Transform"):WaitForChild("Request").OnServerInvoke = function(plr)
		local Character = plr.Character
		if not Character then
			return false
		end
		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		if not Humanoid then
			return false
		end
		if Humanoid.Health <= 0 then
			return false
		end

		if not WaitForData(plr) then
			return false
		end

		local dt = DataManager:GetPlayerData(plr)
		if not dt then
			return false
		end

		local result = false

		if Character:GetAttribute("Transformation") then
			local SavedPlrChar = SavedCharacters:FindFirstChild(tostring(plr.UserId))
			if not SavedPlrChar then
				local rig = ServerStorage:WaitForChild("RIG")
				SavedPlrChar = rig:Clone()
				SavedPlrChar.Name = plr.UserId
				local ok, PlrHumanoidDesc = pcall(function()
					return Players:GetHumanoidDescriptionFromUserIdAsync(plr.UserId)
				end)
				SavedPlrChar.Parent = SavedCharacters
				if ok and PlrHumanoidDesc then
					pcall(function()
						SavedPlrChar:FindFirstChildOfClass("Humanoid"):ApplyDescriptionAsync(PlrHumanoidDesc)
					end)
				end
			end
			if SavedPlrChar then
				result = TransformToRigModule(plr, SavedPlrChar)
			else
				result = false
			end
		else
			local CurrentTransform = dt.Equipments.EquippedTransformation
			if CurrentTransform then
				result = TransformModule(plr, CurrentTransform)
			end
		end

		return result
	end

	Events:WaitForChild("Boosts"):WaitForChild("Get").OnServerInvoke = function(plr)
		local PlrDat = DataManager:GetPlayerData(plr)
		if PlrDat then
			return PlrDat.Boosts
		else
			return false
		end
	end

	ShopRebornEvent.OnServerInvoke = function(plr:Player, itm: string)
		local ItmData = nil;
		for Id, ItemData in RebornShopData do
			if ItemData.ItmTitle == itm then
				ItmData = ItemData
				break
			end
		end

		if ItmData then
			if not WaitForData(plr) then
				return false
			end

			local Ret_result = false
			DataManager:UpdatePlayerData(plr, function(dt)
				local CurrentItmLevel = dt.Equipments.RebornShopData[itm] or 0
				local MaxItemLevel = 1
				if ItmData.Levels and #ItmData.Levels then
					MaxItemLevel = #ItmData.Levels + 1
				end

				if CurrentItmLevel < MaxItemLevel then
					local CurrentPrice = ItmData.StarterPrice
					if CurrentItmLevel > 0 then
						CurrentPrice = ItmData.Levels[CurrentItmLevel].Price
					end

					if CurrentPrice > 0 and CurrentPrice <= dt.Stats.RebornPoints then
						dt.Equipments.RebornShopData[itm] = CurrentItmLevel + 1
						dt.Stats.RebornPoints -= CurrentPrice
						if ItmData.IsTransform then
							table.insert(dt.Equipments.OwnedTransformations, ItmData.IsTransform)
						end
						Ret_result = true
					end
				end
			end)

			if Ret_result then
				RebornEvents:WaitForChild("Back"):FireClient(plr)
			end

			return Ret_result
		else
			return false
		end
	end
end

return Network;