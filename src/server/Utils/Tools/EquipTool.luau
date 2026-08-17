local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")
local DataManager = require(Services:WaitForChild("DataManager"))

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local RemoveFunc = require("./RemoveWeight")
local EquipFunc = require("../GiveAndLoadTool")

local Items = ClientDataStorageMdl.Income_Item

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function PassKey(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

return function(plr: Player, ToolId: number)
	if type(ToolId) ~= "number" or ToolId % 1 ~= 0 or ToolId < 1 then
		return false
	end

	local data = Items[ToolId]
	if not data then
		return false
	end

	local equipped = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local eq = dt.Equipments
		if type(eq.ItemsOwned) ~= "table" then
			eq.ItemsOwned = { 1 }
		end
		if not table.find(eq.ItemsOwned, 1) then
			table.insert(eq.ItemsOwned, 1)
		end

		if IsSpecial(data) then
			local key = PassKey(data)
			if not key or not dt.Gamepasses[key] then
				return
			end
			if not table.find(eq.ItemsOwned, ToolId) then
				table.insert(eq.ItemsOwned, ToolId)
			end
		elseif not table.find(eq.ItemsOwned, ToolId) then
			return
		end

		eq.CurrentItem = ToolId
		RemoveFunc(plr)
		EquipFunc(plr, ToolId)
		equipped = true
		MainRemote:FireClient(plr, "UpdateLocalData", dt)
	end)

	return equipped
end