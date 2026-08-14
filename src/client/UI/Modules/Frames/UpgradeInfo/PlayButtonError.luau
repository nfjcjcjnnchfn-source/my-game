local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local PlayButtonError = {};

PlayButtonError.SavedTxt = nil
PlayButtonError.SavedColor = nil
PlayButtonError.ErrorTime = nil

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ErrorSound = LocalSoundStorage:WaitForChild("Error_Sound")

function PlayButtonError:Play (UpgradeInfo)
	if not PlayButtonError.SavedTxt and UpgradeInfo.Detail.BuyButton.BuyText.Text ~= "Error" then
		PlayButtonError.SavedTxt = UpgradeInfo.Detail.BuyButton.BuyText.Text
	end
	if not PlayButtonError.SavedColor and UpgradeInfo.Detail.BuyButton.BuyText.Text ~= "Error" then
		PlayButtonError.SavedColor = UpgradeInfo.Detail.BuyButton.BuyText.TextColor3
	end
	UpgradeInfo.Detail.BuyButton.BuyText.Text = "Error"
	UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = ClientDataStorage.GuiBtnColor.Error
	ErrorSound:Play()
	PlayButtonError.ErrorTime = tick()
	task.delay(1, function()
		if not PlayButtonError.ErrorTime then
			return
		end
		if tick() - PlayButtonError.ErrorTime >= 1 and PlayButtonError.SavedTxt and PlayButtonError.SavedColor then
			UpgradeInfo.Detail.BuyButton.BuyText.Text = tostring(PlayButtonError.SavedTxt)
			UpgradeInfo.Detail.BuyButton.BuyText.TextColor3 = PlayButtonError.SavedColor
			PlayButtonError.SavedColor = nil
			PlayButtonError.SavedTxt = nil
		end
	end)
end

return PlayButtonError