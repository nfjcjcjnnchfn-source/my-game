local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Bars = {};
Bars.Connections = {};

local LocalPlayer = Players.LocalPlayer

local EffectGuiStorage = ReplicatedStorage:WaitForChild("EffectGuiStorage")
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

function Bars:Init()
	local conn
	conn = Remote.OnClientEvent:Connect(function(type)
		if type == "RankUpMuscle" then
			local Main_Gui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
			local RankUpTxt = EffectGuiStorage.RankUpTxt:Clone()
			RankUpTxt.Parent = Main_Gui
			Debris:AddItem(RankUpTxt, 4)
			RankUpTxt.Visible = true
			SoundService.LocalSoundStorage.RankUp_Sound:Play()
			RankUpTxt:TweenSizeAndPosition(UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0.25, 0, 0, 0), "Out", "Bounce", 1.25, true)
			wait(3)
			RankUpTxt:TweenSizeAndPosition(UDim2.new(0, 0, 0, 0), UDim2.new(0.5, 0, 1, 0), "Out", "Quad", 0.25, true)
			wait(1)
			RankUpTxt.Visible = false
		end
	end)
	table.insert(Bars.Connections, conn)
end

function Bars:Stop()
	for _, conn in pairs(Bars.Connections) do
		conn:Disconnect()
	end
	Bars.Connections = {}
end

return Bars;