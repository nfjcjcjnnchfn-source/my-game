local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local Bars = {};

local moduledata = require(game:GetService("ReplicatedStorage").Shared.Client.LocalData)
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

if not moduledata.IsLoaded then
	repeat task.wait(.1) until moduledata.IsLoaded == true
end

local UpdateRecvConn

function Bars:Init()
	local function UpdatePowerBar(val)
		local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
		local DataMenu = MainGui:WaitForChild("DataMenu_Frame")
		local MuscleBar = DataMenu:WaitForChild("Muscle")
		local CurrentDna = moduledata.Data.Equipments.CurrentDna
		if CurrentDna == "Apophis" then
			CurrentDna = #ClientDataStorage.Bag_Item
		end
		local CurrentDnaData = ClientDataStorage.Bag_Item[CurrentDna]
		local CurrentDnaCapacity = CurrentDnaData.Capacity
		MuscleBar.Status.Text = ClientDataStorage.AddComas(val) .. "/" .. ClientDataStorage.AddComas(CurrentDnaCapacity)
	end
	
	local function UpdateCoinsBar(val)
		local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
		local DataMenu = MainGui:WaitForChild("DataMenu_Frame")
		local CoinsBar = DataMenu:WaitForChild("Cash")
		CoinsBar.Status.Text = ClientDataStorage.AddComas(val)
	end
	
	UpdatePowerBar(moduledata.Data.Stats.CurrentMuscle)
	UpdateCoinsBar(moduledata.Data.Stats.Coins)
	
	Remote.OnClientEvent:Connect(function(tp, bar, dt)
		if tp == "UpdateBar" then
			if bar == "Muscle" then
				UpdatePowerBar(dt)
			elseif bar == "Coins" then
				UpdateCoinsBar(dt)
			end
		end
	end)
end

function Bars:Stop()
	if UpdateRecvConn then
		UpdateRecvConn:Disconnect()
		UpdateRecvConn = nil
	end
end

return Bars;