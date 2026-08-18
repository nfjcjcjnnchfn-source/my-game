local ServerScriptService = game:GetService("ServerScriptService")

local FameUtils = ServerScriptService:WaitForChild("Utils"):WaitForChild("Fame")
local GetData = require(FameUtils:WaitForChild("GetData"))

return function(current_fame)
	return GetData(current_fame).Reward
end