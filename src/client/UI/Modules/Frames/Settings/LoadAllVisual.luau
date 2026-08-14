local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local LocalPlayer = Players.LocalPlayer

local LocalData = require(Client:WaitForChild("LocalData"))
local LoadVisual = require(script.Parent:WaitForChild("LoadVisual"))

return function ()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local SettingsFrame = MainGui:WaitForChild("Setting_Frame")
	local Detail = SettingsFrame:WaitForChild("Detail")
	
	for _, btn in Detail:GetChildren() do
		if btn:IsA("Frame") then
			local CurrentSettingVal = LocalData.Data.Settings[btn.Name]
			LoadVisual(btn, CurrentSettingVal)
		end
	end
end