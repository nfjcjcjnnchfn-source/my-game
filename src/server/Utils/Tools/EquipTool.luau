local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local MainRemote = ReplicatedStorage:WaitForChild("RemoteEvent")
local DataManager = require(Services:WaitForChild("DataManager"))

local RemoveFunc = require("./RemoveWeight")
local EquipFunc = require("../GiveAndLoadTool")

return function (plr : Player, ToolId : number)
	local EquipResult = false
	DataManager:UpdatePlayerData(plr, function ( dt )
		if ToolId == 11 then
			if not dt.Gamepasses["VIP"] then
				return
			else
				if not table.find(dt.Equipments.ItemsOwned, 11) then
					table.insert(dt.Equipments.ItemsOwned, 11)
				end
				if dt.Equipments.BestItem < 11 then
					dt.Equipments.BestItem = 11
				end
				dt.Equipments.CurrentItem = ToolId
				RemoveFunc(plr)
				EquipFunc(plr, ToolId)
				EquipResult = true
				MainRemote:FireClient(plr, "UpdateLocalData", dt)
				return
			end
		end
		if dt.Equipments.BestItem < ToolId then
			EquipResult = false
			return
		end
		if not table.find(dt.Equipments.ItemsOwned, ToolId) then
			EquipResult = false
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
		return
	end)
	return EquipResult
end