local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Died = {};
Died.conns = {};

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local LocalPlayer = Players.LocalPlayer

function Died:Init()
	local current_char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local humanoid = current_char:WaitForChild("Humanoid")
	local new_cnn
	new_cnn = humanoid.Died:Connect(function()
		LocalPlayer.PlayerGui:WaitForChild("Died_Gui").Enabled = true
		LocalPlayer.PlayerGui:WaitForChild("Died_Gui").Died_Frame.DiedTxt.Text = ClientDataStorage.DiedTexts[math.random(1, #ClientDataStorage.DiedTexts)]
	end)
	table.insert(Died.conns, new_cnn)
end

function Died:Stop()
	for _, conn in Died.conns do
		conn:Disconnect()
		conn = nil
	end
	Died.conns = {}
end

return Died;