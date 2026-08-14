local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function(Mdl : Model)
	for _, v in Mdl:GetDescendants() do
		if v:IsA("BasePart") then
			v.CustomPhysicalProperties = ClientDataStorageMdl.CharDefault.CPP
		end
	end
end