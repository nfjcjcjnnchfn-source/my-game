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

local function BestCoinId(list, best, owned)
	if type(best) ~= "number" or best % 1 ~= 0 or best < 1 then
		best = 1
	end
	local data = list[best]
	if data and not IsSpecial(data) then
		return best
	end
	local fallback = 1
	if type(owned) == "table" then
		for _, entry in ipairs(owned) do
			if type(entry) == "number" then
				local entryData = list[entry]
				if entryData and not IsSpecial(entryData) and entry > fallback then
					fallback = entry
				end
			end
		end
	end
	return fallback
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

		eq.BestItem = BestCoinId(Items, eq.BestItem, eq.ItemsOwned)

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