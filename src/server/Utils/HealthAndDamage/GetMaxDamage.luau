local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local TransformDataList = require(Public:WaitForChild("Transformations"))
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

return function(plrdata)
	local Damage = 10;
	Damage = (plrdata.Stats.CurrentMuscle+1) * Damage
	local CurrentStage = plrdata.Equipments.CurrentStage
	local CurrentStageData = ClientDataStorage_Module.Stage_Item[CurrentStage + 1]
	local TransformTotalBoost = 1

	for _, TransformId in plrdata.Equipments.OwnedTransformations do
		local transform_data = TransformDataList[TransformId]
		if transform_data and transform_data.BoostingType == "Gain" then
			TransformTotalBoost = TransformTotalBoost + transform_data.Multiplier
		end
	end
	if CurrentStage then
		Damage *= CurrentStageData.Multiplier
	end
	Damage *= TransformTotalBoost
	if plrdata.Gamepasses.DoubleDamage then
		Damage *= 2
	end
	Damage *= BloodlineData.GetMultiplier(plrdata.Stats.BloodlineTier)
	return Damage
end