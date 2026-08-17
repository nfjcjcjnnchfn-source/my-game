local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Players = {};

Players.Service = game:GetService("Players");
Players.Connections = {};
Players.DiedConnections = {};
Players.Processed = {};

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
local NpcUtils = Utils:WaitForChild("Npc")
local BloodlineUtils = Utils:WaitForChild("Bloodline")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local DataManager = require(Services:WaitForChild("DataManager"))
local CreateLeaderstats = require(script:WaitForChild("CreateLeaderstats"))
local StatsSync = require(script:WaitForChild("StatsSync"))
local HiddenStats = require(script:WaitForChild("HiddenStats"))
local ResizePlr = require(Utils:WaitForChild("ResizePlr"))
local GiveAndLoadTool = require(Utils:WaitForChild("GiveAndLoadTool"))
local GiveAndLoadFistsTool = require(PunchesUtils:WaitForChild("GiveAndLoadFistsTool"))
local GiveAndLoadStompTool = require(StompUtils:WaitForChild("GiveAndLoadStompTool"))
local GodSkill = require(NpcUtils:WaitForChild("GodSkill"))
local RaceSelect = require(BloodlineUtils:WaitForChild("RaceSelect"))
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

local RESPAWN_DELAY = 5
local SPAWN_MAX_ATTEMPTS = 4
local SPAWN_RETRY_DELAY = 0.5

local function Replicate(plr: Player)
	local data = DataManager:GetPlayerData(plr)
	if data then
		MainRemote:FireClient(plr, "UpdateLocalData", data)
	end
end

local function GetWalkSpeed(data)
	local StageData = ClientDataStorage_Module.Stage_Item[data.Equipments.CurrentStage + 1]
	if not StageData then
		return nil
	end
	local FinalWalkSpeed = StageData.WalkSpeed
	if data.Gamepasses["FastRunner"] then
		FinalWalkSpeed *= 2
	end
	if data.Settings.Conceal then
		FinalWalkSpeed = data.Settings.ConcealSpeed
	end
	return FinalWalkSpeed
end

local function ApplyCombatStats(plr: Player, data)
	local MaxHealth = GetMaxHealths(data)
	plr:SetAttribute("MaxHealth", MaxHealth)
	plr:SetAttribute("Damage", GetMaxDamage(data))

	local hp_data = HealthData[plr.UserId]
	if hp_data then
		local previous_max = hp_data._max_health
		hp_data._max_health = MaxHealth
		if type(hp_data._health) ~= "number" or hp_data._health > MaxHealth or hp_data._health == previous_max then
			hp_data._health = MaxHealth
		end
		hp_data:Update()
	end

	return MaxHealth
end

local function DisconnectDied(Plr: Player)
	local conn = Players.DiedConnections[Plr.UserId]
	if conn then
		conn:Disconnect()
		Players.DiedConnections[Plr.UserId] = nil
	end
end

local function BindDied(Plr: Player, Char: Model)
	local Humanoid = Char:FindFirstChildOfClass("Humanoid")
	if not Humanoid then
		return
	end
	DisconnectDied(Plr)
	Players.DiedConnections[Plr.UserId] = Humanoid.Died:Connect(function()
		if Plr.Character ~= Char then
			return
		end
		if Plr:GetAttribute("Transforming") then
			return
		end
		DisconnectDied(Plr)
		PlayDieEffect(Plr)
		task.wait(RESPAWN_DELAY)
		if Plr.Parent and Plr:GetAttribute("DataLoaded") then
			Plr:LoadCharacterAsync()
		end
	end)
end

local function OnCharacterAdded(Char: Model)
	local Plr = Players.Service:GetPlayerFromCharacter(Char)
	if not Plr then
		return
	end

	DisconnectDied(Plr)

	local PlrData = DataManager:GetPlayerData(Plr)
	if not PlrData or not Plr:GetAttribute("DataLoaded") then
		return
	end

	local IsTransformed = Char:GetAttribute("Transformation") ~= nil

	if not IsTransformed then
		GiveAndLoadTool(Plr, PlrData.Equipments.CurrentItem)
		GiveAndLoadFistsTool(Plr)
		GiveAndLoadStompTool(Plr)
		GodSkill.LoadOnSpawn(Plr, PlrData)
	end

	LoadCharacterOnSpawn(Plr, Char)

	if PlrData.Settings.Conceal then
		ResizePlr(Plr, PlrData.Settings.ConcealPower)
	else
		ResizePlr(Plr, PlrData.Stats.CurrentMuscle)
	end

	CPP(Char)
	NoCollideChar(Char)

	local Humanoid = Char:FindFirstChildOfClass("Humanoid") or Char:WaitForChild("Humanoid", 10)
	if not Humanoid then
		return
	end

	local FinalWalkSpeed = GetWalkSpeed(PlrData)
	if FinalWalkSpeed then
		Humanoid.WalkSpeed = FinalWalkSpeed
	end

	if not IsTransformed then
		Humanoid.Health = 100
	end

	Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	Humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged

	BindDied(Plr, Char)

	StatsSync.Reset(Plr)
	StatsSync.Push(Plr)
end

local function SpawnCharacter(player: Player)
	for _ = 1, SPAWN_MAX_ATTEMPTS do
		if not player:IsDescendantOf(Players.Service) then
			return false
		end
		if player.Character then
			return true
		end

		pcall(function()
			player:LoadCharacterAsync()
		end)

		if player.Character then
			return true
		end

		task.wait(SPAWN_RETRY_DELAY)
	end

	return player.Character ~= nil
end

local function LoadGamepasses(player: Player, UserData)
	pcall(function()
		CheckGps(player, UserData)
	end)

	if not player:IsDescendantOf(Players.Service) then
		return
	end

	local granted = {}
	if type(UserData.Gamepasses) == "table" then
		for name, owned in pairs(UserData.Gamepasses) do
			if owned == true then
				granted[name] = true
			end
		end
	end

	DataManager:UpdatePlayerData(player, function(dt)
		for name in pairs(granted) do
			dt.Gamepasses[name] = true
		end
	end)

	local data = DataManager:GetPlayerData(player)
	if not data then
		return
	end

	ApplyCombatStats(player, data)

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local FinalWalkSpeed = GetWalkSpeed(data)
		if humanoid and FinalWalkSpeed then
			humanoid.WalkSpeed = FinalWalkSpeed
		end
	end

	StatsSync.Push(player)
end

local function LoadBadges(player: Player, UserData)
	local BadgeIds = {}
	table.insert(BadgeIds, ClientDataStorage_Module.BadgeID.StickMan)
	for i = 1, UserData.Equipments.BestStage do
		table.insert(BadgeIds, ClientDataStorage_Module.BadgeID["Stage" .. i])
	end
	for i = 1, UserData.Stats.Reborns do
		local RebornData = ClientDataStorage_Module.Reborns[i]
		if RebornData and RebornData.BadgeId then
			table.insert(BadgeIds, RebornData.BadgeId)
		end
	end
	for _, BadgeId in BadgeIds do
		if not BadgeId then
			continue
		end
		if not player:IsDescendantOf(Players.Service) then
			return
		end
		local ok, owned = pcall(function()
			return BadgeService:UserHasBadgeAsync(player.UserId, BadgeId)
		end)
		if ok and not owned then
			pcall(function()
				BadgeService:AwardBadgeAsync(player.UserId, BadgeId)
			end)
		end
	end
end

local function LoadAutoClickerAccess(player: Player)
	local ok, IsFavoritedGame = pcall(function()
		return require(API:WaitForChild("CheckFavoritesInGame"))(player)
	end)
	if not ok or not IsFavoritedGame then
		return
	end
	local inGroup = false
	pcall(function()
		inGroup = player:IsInGroupAsync(34674811)
	end)
	if inGroup then
		player:SetAttribute("HasAutoClicker", true)
	end
end

function Players:OnPlayerAdded(player: Player)
	if self.Processed[player.UserId] then
		return
	end
	self.Processed[player.UserId] = true

	local UserData = DataManager:LoadPlayer(player)
	if not UserData then
		self.Processed[player.UserId] = nil
		if player:IsDescendantOf(Players.Service) then
			player:Kick("Failed to load your data. Please rejoin.")
		end
		return
	end

	if UserData.BanData.BanTime ~= 0 then
		if UserData.BanData.BanTime == -1 then
			player:Kick("You have been permanently banned from this game. Reason: " .. UserData.BanData.BanReason)
			return
		elseif UserData.BanData.BanTime > 0 then
			player:Kick("You have been banned from this game. Reason: " .. UserData.BanData.BanReason .. " | Ban Time: " .. os.date("%Y-%m-%d %H:%M:%S", os.time() + UserData.BanData.BanTime) .. " UTC")
			return
		end
	end

	if not player:IsDescendantOf(Players.Service) then
		return
	end

	HiddenStats.Create(player, UserData)
	GodSkill.Push(player, UserData)
	CreateLeaderstats(player, UserData.leaderstats)

	local PlrMaxHealth = GetMaxHealths(UserData)
	player:SetAttribute("MaxHealth", PlrMaxHealth)
	player:SetAttribute("Damage", GetMaxDamage(UserData))
	player.CameraMaxZoomDistance = 3000

	local hp_manage = HeatlhController.register(player, PlrMaxHealth)

	self.Connections[player.UserId] = player.CharacterAdded:Connect(OnCharacterAdded)

	player:SetAttribute("DataLoaded", true)
	MainRemote:FireClient(player, "UpdateLocalData", UserData)
	StatsSync.Push(player)

	task.spawn(function()
		if not SpawnCharacter(player) then
			return
		end

		hp_manage:OnSpawn()
		hp_manage:InitAutoHealth()

		local character = player.Character
		if character then
			character:WaitForChild("Humanoid", 10)
			character:WaitForChild("HumanoidRootPart", 10)
		end

		if not player:IsDescendantOf(Players.Service) then
			return
		end

		Replicate(player)
		CreateGoldConn(player)
		StatsSync.Push(player)
	end)

	task.spawn(function()
		LoadGamepasses(player, UserData)
	end)

	task.spawn(function()
		LoadAutoClickerAccess(player)
	end)

	task.spawn(function()
		LoadBadges(player, UserData)
	end)
end

function Players:OnPlayerRemoved(player)
	self.Processed[player.UserId] = nil
	player:SetAttribute("DataLoaded", nil)
	StatsSync.Clear(player)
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
	RaceSelect.Init()
	StatsSync.Start()
	self.Service.CharacterAutoLoads = false
	self.Service.PlayerAdded:Connect(function(p)
		self:OnPlayerAdded(p)
	end)
	self.Service.PlayerRemoving:Connect(function(p)
		self:OnPlayerRemoved(p)
	end)
	for _, p in self.Service:GetPlayers() do
		task.spawn(function()
			self:OnPlayerAdded(p)
		end)
	end
end

return Players;