local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorage_Mdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

return function(plr : Player, stage_id : number)
	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		local CurrentBestStage = dt.Equipments.BestStage
		if CurrentBestStage < stage_id then
			EquipResult = false
			return
		end
		local NewStageData = ClientDataStorage_Mdl.Stage_Item[stage_id+1]
		if not NewStageData then
			EquipResult = false
			return
		end
		dt.Equipments.CurrentStage = stage_id
		dt.leaderstats.Stage = stage_id
		local FinalWalkSpeed = NewStageData.WalkSpeed
		if dt.Gamepasses["FastRunner"] then
			FinalWalkSpeed *= 2
		end
		if plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
			plr.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = FinalWalkSpeed
		end
		RemoteEvent:FireClient(plr, "UpdateLocalData", dt)
		EquipResult = true
		return
	end)
	return EquipResult
end