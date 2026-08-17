local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local LocalData = require(Client:WaitForChild("LocalData"))

return function(old, new)
	if not LocalData.Data or not LocalData.Data.Equipments then
		return false
	end
	return LocalData.Data.Equipments.BestStage == new
end