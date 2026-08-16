local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")
local DataManager = require(Services:WaitForChild("DataManager"))

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorageMdl = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local RemoveFunc = require("./RemoveWeight")
local EquipFunc = require("../GiveAndLoadTool")

local Items = ClientDataStorageMdl.Income_Item
local GamePasses = ClientDataStorageMdl.GamePass

local function IsSpecial(data)
	return data ~= nil and (data.VipItem == true or data.GamePassItem == true)
end

local function RequiredPass(data)
	if data.GamePassKey then
		return data.GamePassKey
	end
	if data.VipItem then
		return "VIP"
	end
	return nil
end

return function(plr: Player, ToolId: number)
	local ItmData = Items[ToolId]
	if not ItmData then
		return false
	end

	local special = IsSpecial(ItmData)
	local passKey = special and RequiredPass(ItmData) or nil

	if special then
		local passData = passKey and GamePasses[passKey]
		if not passData then
			return false
		end
		local pdata = DataManager:GetPlayerData(plr)
		if not pdata then
			return false
		end
		if not pdata.Gamepasses[passKey] then
			pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, plr, passData.Id)
			return false
		end
	end

	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function(dt)
		if special then
			if not passKey or not dt.Gamepasses[passKey] then
				return
			end
			if not table.find(dt.Equipments.ItemsOwned, ToolId) then
				table.insert(dt.Equipments.ItemsOwned, ToolId)
			end
		elseif not table.find(dt.Equipments.ItemsOwned, ToolId) then
			return
		end

		if dt.Equipments.CurrentItem == ToolId then
			EquipResult = true
			return
		end

		dt.Equipments.CurrentItem = ToolId
		RemoveFunc(plr)
		EquipFunc(plr, ToolId)
		EquipResult = true
		MainRemote:FireClient(plr, "UpdateLocalData", dt)
	end)
	return EquipResult
end