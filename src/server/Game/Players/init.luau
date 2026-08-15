local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Players = {};

Players.Service = game:GetService("Players");
Players.Connections = {};
Players.DiedConnections = {};

local Services  = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local API = Utils:WaitForChild("API")
local HpAndDmgUtils = Utils:WaitForChild("HealthAndDamage")
local Game = ServerScriptService:WaitForChild("Game")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local DATA = ServerScriptService:WaitForChild("Data")
local CharacterUtils = Utils:WaitForChild("Character")
local PunchesUtils = Utils:WaitForChild("Punches")
local StompUtils = Utils:WaitForChild("Stomp")
local StagesUtils = Utils:WaitForChild("Stages")
local MarketPlaceUtils = Utils:WaitForChild("Marketplace")
local GoldUtils = Utils:WaitForChild("Gold")

local DataManager = require(Services:WaitForChild("DataManager"))
local CreateLeaderstats = require(script:WaitForChild("CreateLeaderstats"))
local HiddenStats = require(script:WaitForChild("HiddenStats"))
local ResizePlr = require(Utils:WaitForChild("ResizePlr"))
local GiveAndLoadTool = require(Utils:WaitForChild("GiveAndLoadTool"))
local GiveAndLoadFistsTool = require(PunchesUtils:WaitForChild("GiveAndLoadFistsTool"))
local GiveAndLoadStompTool = require(StompUtils:WaitForChild("GiveAndLoadStompTool"))
local CPP = require(Utils:WaitForChild("CPP"))
local HeatlhController = require(Game:WaitForChild("HealthController"))
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local LoadCharacterOnSpawn = require(Utils:WaitForChild("LoadCharacterOnSpawn"))
local HealthData = require(DATA:WaitForChild("HealthsData"))
local GetMaxHealths = require(HpAndDmgUtils:WaitForChild("GetMaxHealths"))
local GetMaxDamage = require(HpAndDmgUtils:WaitForChild("GetMaxDamage"))
local NoCollideChar = require(CharacterUtils:WaitForChild("NoCollide"))
local PlayDieEffect = require(StagesUtils:WaitForChild("PlayDieEffect"))
local CheckGps = require(MarketPlaceUtils:WaitForChild("CheckAndLoadGp"))
local CreateGoldConn = require(GoldUtils:WaitForChild("CreateGoldConnection"))

local function OnCharacterAdded(Char : Model)
	local Plr = Players.Service:GetPlayerFromCharacter(Char)
	local PlrData = DataManager:GetPlayerData(Plr)
	GiveAndLoadTool(Plr, PlrData.Equipments.CurrentItem)
	GiveAndLoadFistsTool(Plr)
	GiveAndLoadStompTool(Plr)
	LoadCharacterOnSpawn(Plr, Char)
	if PlrData.Settings.Conceal then
		ResizePlr(Plr, PlrData.Settings.ConcealPower)
	else
		ResizePlr(Plr, PlrData.Stats.CurrentMuscle)
	end
	CPP(Char)
	NoCollideChar(Char)
	local StageData = ClientDataStorage_Module.Stage_Item[PlrData.Equipments.CurrentStage + 1]
	local FinalWalkSpeed = StageData.WalkSpeed
	if PlrData.Gamepasses["FastRunner"] then
		FinalWalkSpeed *= 2
	end
	if PlrData.Settings.Conceal then
		FinalWalkSpeed = PlrData.Settings.ConcealSpeed
	end
	Char:FindFirstChildOfClass("Humanoid").WalkSpeed = FinalWalkSpeed
	if Players.DiedConnections[Plr.UserId] then
		Players.DiedConnections[Plr.UserId]:Disconnect()
		Players.DiedConnections[Plr.UserId] = nil
	end
	Char:FindFirstChildOfClass("Humanoid").Health = 100
	Players.DiedConnections[Plr.UserId] = Plr.Character:WaitForChild("Humanoid").Died:Connect(function()
		PlayDieEffect(Plr)
		task.wait(5)
		Plr:LoadCharacterAsync()
	end)
	if not Char:FindFirstChildOfClass("Humanoid") then
		Char:WaitForChild("Humanoid")
	end
	Char:FindFirstChildOfClass("Humanoid").DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	Char:FindFirstChildOfClass("Humanoid").HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
end

function Players:OnPlayerAdded(player : Player)
	local UserData = DataManager:LoadPlayer(player)
	if UserData then
		if UserData.BanData.BanTime ~= 0 then
			if UserData.BanData.BanTime == -1 then
				player:Kick("You have been permanently banned from this game. Reason: " .. UserData.BanData.BanReason)
			elseif UserData.BanData.BanTime > 0 then
				player:Kick("You have been banned from this game. Reason: " .. UserData.BanData.BanReason .. " | Ban Time: " .. os.date("%Y-%m-%d %H:%M:%S", os.time() + UserData.BanData.BanTime) .. " UTC")
			end
		end
		CheckGps(player, UserData)
		local PlrMaxHealth = GetMaxHealths(UserData)
		player:SetAttribute("MaxHealth", PlrMaxHealth)
		local hp_manage = HeatlhController.register(player, PlrMaxHealth)
		CreateLeaderstats(player, UserData.leaderstats)
		HiddenStats.Create(player, UserData)
		local IsFavoritedGame = require(API:WaitForChild("CheckFavoritesInGame"))(player)
		if IsFavoritedGame and player:IsInGroupAsync(34674811) then
			player:SetAttribute("HasAutoClicker", true)
		end
		self.Connections[player.UserId] = player.CharacterAdded:Connect(OnCharacterAdded)
		local CurrentDamage = GetMaxDamage(UserData)
		player:SetAttribute("Damage", CurrentDamage)
		player:LoadCharacterAsync()
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		player.CameraMaxZoomDistance = 3000
		hp_manage:OnSpawn()
		hp_manage:InitAutoHealth()
		if not BadgeService:UserHasBadgeAsync(player.User, ClientDataStorage_Module.BadgeID.StickMan) then
			BadgeService:AwardBadgeAsync(player.User, ClientDataStorage_Module.BadgeID.StickMan)
		end
		local BestStage = UserData.Equipments.BestStage
		local BestReborn = UserData.Stats.Reborns
		for i=1, BestStage do
			if not BadgeService:UserHasBadgeAsync(player.User, ClientDataStorage_Module.BadgeID["Stage" .. i]) then
				BadgeService:AwardBadgeAsync(player.User, ClientDataStorage_Module.BadgeID["Stage" .. i])
			end
		end
		for i=1, BestReborn do
			if ClientDataStorage_Module.Reborns[i] and ClientDataStorage_Module.Reborns[i].BadgeId and not BadgeService:UserHasBadgeAsync(player.User, ClientDataStorage_Module.Reborns[i].BadgeId) then
				BadgeService:AwardBadgeAsync(player.User, ClientDataStorage_Module.Reborns[i].BadgeId)
			end
		end
		Players.DiedConnections[player.UserId] = player.Character:WaitForChild("Humanoid").Died:Connect(function()
			PlayDieEffect(player)
			task.wait(5)
			player:LoadCharacterAsync()
		end)
		player.Character:WaitForChild("Humanoid")
		player.Character:WaitForChild("HumanoidRootPart")
		ReplicatedStorage:WaitForChild("RemoteEvent"):FireClient(player, "UpdateLocalData", UserData)
		CreateGoldConn(player)
	end
end

function Players:OnPlayerRemoved(player)
	if self.Connections[player.UserId] then
		self.Connections[player.UserId]:Disconnect()
		self.Connections[player.UserId] = nil
	end
	if self.DiedConnections[player.UserId] then
		self.DiedConnections[player.UserId]:Disconnect()
		self.DiedConnections[player.UserId] = nil
	end
	if HealthData[player.UserId] then
		HealthData[player.UserId]:Disconnect()
		HealthData[player.UserId] = nil
	end
end

function Players:Init()
	self.Service.PlayerAdded:Connect(function(p)
		self:OnPlayerAdded(p)
	end)
	self.Service.PlayerRemoving:Connect(function(p)
		self:OnPlayerRemoved(p)
	end)
end

return Players;