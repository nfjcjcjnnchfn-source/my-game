local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Events = ReplicatedStorage:WaitForChild("Events")
local HuntEvents = Events:WaitForChild("Hunt")
local MarketplaceEvents = Events:WaitForChild("Marketplace")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local HuntRequest = HuntEvents:WaitForChild("Request")
local NativePurchase = MarketplaceEvents:WaitForChild("NativePurchase")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local ErrorSound = LocalSoundStorage:WaitForChild("Error_Sound")

local LocalData = require(Client:WaitForChild("LocalData"))

local function Hunt(Target: string)
	if LocalData.Data.Gamepasses["Hunter"] then
		if Target ~= "" then
			local Result, err = HuntRequest:InvokeServer(Target)
			if not Result then
				ErrorSound:Play()
			end
			return Result, err
		else
			ErrorSound:Play()
			return false, "You must enter a username."
		end
	else
		NativePurchase:FireServer("Hunter")
	end
	return false, "You don't have the Hunter gamepass."
end

return Hunt