local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

return function(plrdata)
	local Healths = 100;
	Healths = Healths * (plrdata.Stats.CurrentMuscle+1)
	local CurrentStage = plrdata.Equipments.CurrentStage
	local CurrentStageData = ClientDataStorage_Module.Stage_Item[CurrentStage + 1]
	if CurrentStage then
		Healths *= CurrentStageData.Multiplier
	end
	if plrdata.Gamepasses.DoubleHealth then
		Healths *= 2
	end
	Healths *= BloodlineData.GetMultiplier(plrdata.Stats.BloodlineTier)
	return Healths
end