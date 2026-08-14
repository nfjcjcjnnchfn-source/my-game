local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local PlayerHunter = {}

local LocalPlayer = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")

local LocalData = require(Client:WaitForChild("LocalData"))
local Hunt = require(script.Hunt)

if not LocalData.IsLoaded then
	repeat task.wait(.1) until LocalData.IsLoaded
end

function PlayerHunter:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local HuntFrame = MainGui:WaitForChild("PlayerHunter_Frame")
	local Bg = HuntFrame:WaitForChild("Bg_Image")
	local CloseBtn = Bg:WaitForChild("CloseBtn")
	local bg = Bg:WaitForChild("Bg_Image")
	local TeleportBtn = bg:WaitForChild("TeleportBtn")
	local TeleportBox = bg:WaitForChild("TeleportBox")
	
	CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		HuntFrame.Visible = false
	end)
	
	TeleportBtn.Activated:Connect(function()
		ClickSound:Play()
		local Target = tostring(TeleportBox.Text)
		local hunt_result, err = Hunt(Target)
		if hunt_result then
			TeleportBox.Text = "Success! " .. tostring(err)
		else
			TeleportBox.Text = "Error! " .. tostring(err)
		end
	end)
	
end

function PlayerHunter:Stop()
	
end

return PlayerHunter;