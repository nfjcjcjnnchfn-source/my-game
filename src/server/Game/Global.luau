local ServerScriptService = game:GetService("ServerScriptService")
local MessangingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Global = {};
Global.EventsData = {};

local remoteEvent = ReplicatedStorage:WaitForChild("AnnouncementEvent")
local Utils = ServerScriptService:WaitForChild("Utils")
local EventsUtils = Utils:WaitForChild("Events")
local Events = ReplicatedStorage:WaitForChild("Events")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local AdminAbuseEvents = Events:WaitForChild("AdminAbuse")

local RegisterEventOnClient = AdminAbuseEvents:WaitForChild("RegisterEventOnClient")
local RequestEvents = AdminAbuseEvents:WaitForChild("Request")

local Config = require(Public:WaitForChild("Configuration"))
local NightEvent = require(EventsUtils:WaitForChild("NightEvent"))

function Global:Init()
	MessangingService:SubscribeAsync("GlobalAnnounce", function(data)
		local Data = data.Data
		local annoncer = Data[1]
		local text = Data[2]
		local sender_id = Data[3]
		local color = Data[4]
		local ret = Color3.fromRGB(255,255,255)
		if color and tonumber(color.R) and tonumber(color.G) and tonumber(color.B) then
			ret = Color3.fromRGB(tonumber(color.R)*255, tonumber(color.G)*255, tonumber(color.B)*255)
		end
		remoteEvent:FireAllClients(text, annoncer, sender_id, ret)
	end)
	MessangingService:SubscribeAsync("StartGlobalNightEvent", function(data)
		local Data = data.Data
		local executor = Data[1]
		local TIME = Data[2]
		local boosting_type = Data[3]
		local boost = Data[4]
		NightEvent:Start()
		Config.Boosts[boosting_type] += boost
		Global.EventsData["Global Night Event"] = {
			executor = executor,
			TIME = (os.time() + TIME),
			boosting_type = boosting_type,
			boost = boost
		};
		RegisterEventOnClient:FireAllClients({"Global Night Event", boost, boosting_type, TIME})
		task.wait(TIME)
		NightEvent:Stop()
		Config.Boosts[boosting_type] -= boost
	end)
	
	RequestEvents.OnServerInvoke = function()
		if not Global.EventsData then
			return false;
		end
		
		local return_table = {};
		
		for Key, EventData in Global.EventsData do
			local return_data = {};
			return_data[1] = Key
			return_data[2] = EventData.boost
			return_data[3] = EventData.boosting_type
			return_data[4] = EventData.TIME - os.time()
			table.insert(return_table, return_data)
		end
		
		return return_table;
	end
end

return Global;