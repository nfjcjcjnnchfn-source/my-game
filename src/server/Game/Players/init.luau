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
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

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

local RESPAWN_DELAY = 5

local function Replicate(plr: Player)
	local data = DataManager:GetPlayerData(plr)
	if data then
		MainRemote:FireClient(plr, "UpdateLocalData", data)
	end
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
		if Plr.Parent then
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
	if not PlrData then
		return
	end

	local IsTransformed = Char:GetAttribute("Transformation") ~= nil

	if not IsTransformed then
		GiveAndLoadTool(Plr, PlrData.Equipments.CurrentItem)
		GiveAndLoadFistsTool(Plr)
		GiveAndLoadStompTool(Plr)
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

	local StageData = ClientDataStorage_Module.Stage_Item[PlrData.Equipments.CurrentStage + 1]
	if StageData then
		local FinalWalkSpeed = StageData.WalkSpeed
		if PlrData.Gamepasses["FastRunner"] then
			FinalWalkSpeed *= 2
		end
		if PlrData.Settings.Conceal then
			FinalWalkSpeed = PlrData.Settings.ConcealSpeed
		end
		Humanoid.WalkSpeed = FinalWalkSpeed
	end

	if not IsTransformed then
		Humanoid.Health = 100
	end

	Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	Humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged

	BindDied(Plr, Char)
end

function Players:OnPlayerAdded(player: Player)
	local UserData = DataManager:LoadPlayer(player)
	if not UserData then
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

	CheckGps(player, UserData)

	if not player:IsDescendantOf(Players.Service) then
		return
	end

	HiddenStats.Create(player, UserData)

	local PlrMaxHealth = GetMaxHealths(UserData)
	player:SetAttribute("MaxHealth", PlrMaxHealth)
	player:SetAttribute("Damage", GetMaxDamage(UserData))
	player.CameraMaxZoomDistance = 3000

	local hp_manage = HeatlhController.register(player, PlrMaxHealth)

	CreateLeaderstats(player, UserData.leaderstats)

	MainRemote:FireClient(player, "UpdateLocalData", UserData)

	self.Connections[player.UserId] = player.CharacterAdded:Connect(OnCharacterAdded)

	task.spawn(function()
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
	end)

	player:LoadCharacterAsync()
	if not player.Character then
		player.CharacterAdded:Wait()
	end

	hp_manage:OnSpawn()
	hp_manage:InitAutoHealth()

	task.spawn(function()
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
			local ok, owned = pcall(function()
				return BadgeService:UserHasBadgeAsync(player.UserId, BadgeId)
			end)
			if ok and not owned then
				pcall(function()
					BadgeService:AwardBadgeAsync(player.UserId, BadgeId)
				end)
			end
		end
	end)

	if player.Character then
		player.Character:WaitForChild("Humanoid", 10)
		player.Character:WaitForChild("HumanoidRootPart", 10)
	end

	Replicate(player)
	CreateGoldConn(player)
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