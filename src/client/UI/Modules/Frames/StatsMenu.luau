local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local StatsMenuManager = {};
StatsMenuManager.Connections = {};
local SavedSize = 1
local SavedSpeed = 16

if not LocalData.IsLoaded then
	repeat
		task.wait(.1)
	until LocalData.IsLoaded
end

function StatsMenuManager:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local StatsFrame = MainGui:WaitForChild("Stats_Frame")
	local CloseBtn = StatsFrame:WaitForChild("CloseBtn")
	local Details = StatsFrame:WaitForChild("DetailsF")
	
	local CloseConn
	local RemoteUpdateConn
	
	CloseConn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		StatsFrame.Visible = false
	end)
	
	local function UpdateName()
		Details:FindFirstChild("NameF").ValueTxt.Text = "@" .. LocalPlayer.Name
	end
	
	local function UpdateFame()
		local CurrentFameNumber = LocalData.Data.Stats.CurrentFame or 0
		local FormatedFame = ClientDataStorage_Module.AddComas(CurrentFameNumber)
		Details.CurrentFameF.ValueTxt.Text = FormatedFame
	end

	local function UpdateTotalMuscle()
		local TotalMuscle = LocalData.Data.Stats.TotalMuscle or 0
		local FormatedMuscle = ClientDataStorage_Module.AddComas(TotalMuscle)
		Details.TotalMuscleF.ValueTxt.Text = FormatedMuscle
	end

	local function UpdateCurrentMuscle()
		local CurrentMuscle = LocalData.Data.Stats.CurrentMuscle or 0
		local FormatedMuscle = ClientDataStorage_Module.AddComas(CurrentMuscle)
		Details.CurrentMuscleF.ValueTxt.Text = FormatedMuscle
	end

	local function UpdateMaxHealths()
		local MaxHealth = LocalPlayer:GetAttribute("MaxHealth") or 100
		local FormatedMaxHealth = ClientDataStorage_Module.AddComas(MaxHealth)
		Details.CurrentHealthF.ValueTxt.Text = FormatedMaxHealth
	end

	local function UpdateCurrentDamage()
		local CurrentDamage = LocalPlayer:GetAttribute("Damage") or 1
		local FormatedCurrentDamage = ClientDataStorage_Module.AddComas(CurrentDamage)
		Details.CurrentDamageF.ValueTxt.Text = FormatedCurrentDamage
	end
	
	local function UpdateTimePlayed()
		local CurrentTime = LocalData.Data.Stats.TimePlayed or 0
		local FormatedTime = ClientDataStorage_Module.FormatTime(CurrentTime)
		Details.TimePlayedF.ValueTxt.Text = FormatedTime
	end

	local function UpdateCurrentSize()
		local CurrentChar = LocalPlayer.Character
		if CurrentChar then
			local Humanoid = CurrentChar:FindFirstChild("Humanoid")
			if Humanoid then
				local CurrentSize = Humanoid.HipHeight or 1
				local FormatedCurrentSize = ClientDataStorage_Module.AddComas(CurrentSize)
				Details.CurrentSizeF.ValueTxt.Text = FormatedCurrentSize
			end
		end
	end

	local function UpdateSpeed()
		local CurrentStage = LocalData.Data.Equipments.CurrentStage
		local CurrentWalkSpeed = ClientDataStorage_Module.Stage_Item[CurrentStage + 1].WalkSpeed or 16
		local HasGamepass = LocalData.Data.Gamepasses["FastRunner"] or false
		if HasGamepass then
			CurrentWalkSpeed = CurrentWalkSpeed * 2
		end
		local FormatedCurrentWalkSpeed = ClientDataStorage_Module.AddComas(CurrentWalkSpeed)
		Details.CurrentSpeedF.ValueTxt.Text = FormatedCurrentWalkSpeed
	end
	
	local function UpdateAll()
		UpdateName()
		UpdateFame()
		UpdateTotalMuscle()
		UpdateCurrentMuscle()
		UpdateMaxHealths()
		UpdateCurrentDamage()
		UpdateCurrentSize()
		UpdateSpeed()
		UpdateTimePlayed()
	end
	
	UpdateAll()
	
	RemoteUpdateConn = Remote.OnClientEvent:Connect(function(tp, dt)
		if tp == "UpdateLocalData" then
			task.wait(.1)
			UpdateAll()
		end
	end)
	
	table.insert(StatsMenuManager.Connections, CloseConn)
	table.insert(StatsMenuManager.Connections, RemoteUpdateConn)
end

function StatsMenuManager:Stop()
	for _, conn in StatsMenuManager.Connections do
		conn:Disconnect()
		conn = nil
	end
end

return StatsMenuManager;