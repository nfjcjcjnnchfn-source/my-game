local ServerScriptService = game:GetService("ServerScriptService")

local Utils = ServerScriptService:WaitForChild("Utils")
local FameUtils = Utils:WaitForChild("Fame")

local FameData = require(FameUtils:WaitForChild("FameData"))

return function(current_fame: number)
	local CurrentFame = tonumber(current_fame) or 0
	local SavedFameData = FameData.NeutralData;
	if CurrentFame > 0 then
		for i,v in ipairs(FameData.GoodList) do
			if v.Need <= CurrentFame then
				SavedFameData = v
			else
				break
			end
		end
	elseif CurrentFame < 0 then
		for i, v in ipairs(FameData.BadList) do
			if v.Need >= CurrentFame then
				SavedFameData = v
			else
				break
			end
		end
	end
	return SavedFameData.Title
end