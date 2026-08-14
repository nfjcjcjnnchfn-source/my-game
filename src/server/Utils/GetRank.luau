local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function(Muscle : number)
	local SavedRank = ClientDataStorageMdl.Rank[1]
	for id, rank_data in ClientDataStorageMdl.Rank do
		if Muscle >= rank_data.Muscle then
			SavedRank = rank_data
		else
			return SavedRank
		end
	end
	return SavedRank
end