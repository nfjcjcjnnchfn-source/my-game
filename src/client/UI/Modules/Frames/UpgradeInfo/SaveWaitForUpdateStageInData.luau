local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function(old, new)
	local atts = 0
	repeat
		task.wait(.05)
		atts += 1
	until LocalData.Data.Equipments.BestStage == new or atts >= 20
	if atts >= 20 then
		return false
	else
		return true
	end
end