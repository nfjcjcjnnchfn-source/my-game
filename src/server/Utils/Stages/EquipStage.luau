local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local DataManager = require(Services:WaitForChild("DataManager"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local RemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvent")

return function(plr: Player, stageId: number)
	if type(stageId) ~= "number" or stageId < 0 or stageId % 1 ~= 0 then
		return false
	end

	local equipped = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local equipments = dt.Equipments
		if stageId > equipments.BestStage then
			return
		end

		local stageData = ClientDataStorage.Stage_Item[stageId + 1]
		if not stageData then
			return
		end

		equipments.CurrentStage = stageId
		dt.leaderstats.Stage = stageId

		local speed = stageData.WalkSpeed
		if dt.Gamepasses["FastRunner"] then
			speed *= 2
		end
		if dt.Settings.Conceal then
			speed = dt.Settings.ConcealSpeed
		end

		local character = plr.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = speed
		end

		RemoteEvent:FireClient(plr, "UpdateLocalData", dt)
		equipped = true
	end)

	return equipped
end