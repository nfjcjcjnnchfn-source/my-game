local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")

local DataManager = require(Services:WaitForChild("DataManager"))

return function(plr: Player, TransformId: string)
	local result = false
	DataManager:UpdatePlayerData(plr, function(dt)
		if table.find(dt.Equipments.OwnedTransformations, TransformId) then
			dt.Equipments.EquippedTransformation = TransformId
			result = true
			MainRemote:FireClient(plr, "UpdateLocalData", dt)
			return
		else
			return	
		end
	end)
	return result
end