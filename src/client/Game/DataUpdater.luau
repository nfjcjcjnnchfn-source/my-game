local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataUpdater = {}

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

local LocalData = require(Client:WaitForChild("LocalData"))

function DataUpdater.Init()
	Remote.OnClientEvent:Connect(function(tp, dt)
		if tp == "UpdateLocalData" then
			LocalData.Data = dt
			LocalData.IsLoaded = true
		end
	end)
end

return DataUpdater