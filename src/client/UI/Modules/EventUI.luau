local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Events = {};
Events.Connections = {};
Events.Whilest = 0;
Events.WhileList = {};

local LocalPlayer = Players.LocalPlayer

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local EventsR = ReplicatedStorage:WaitForChild("Events")
local AdminAbuseEvents = EventsR:WaitForChild("AdminAbuse")
local RegisterEventOnClient = AdminAbuseEvents:WaitForChild("RegisterEventOnClient")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

function Events:Init()
	local EventGui = LocalPlayer.PlayerGui:WaitForChild("Events")
	local EventTemplate = EventGui:WaitForChild("Corner"):WaitForChild("Template")
	local EventsData = AdminAbuseEvents:WaitForChild("Request"):InvokeServer("GetEvents")
	if EventsData then
		for _, EventData in EventsData do
			local NewEvent = EventTemplate:Clone()
			NewEvent.Parent = EventTemplate.Parent
			local Name = EventData[1]
			local boost = EventData[2]
			local event_type = EventData[3]
			local TIME = EventData[4]
			NewEvent.Name = Name
			NewEvent.Text = Name .. " (x" .. boost .. " " .. event_type .. "): " .. ClientDataStorage.FormatTime(TIME)
			NewEvent.Visible = true
			task.spawn(function()
				local Registred = Events.Whilest + 1
				Events.Whilest = Registred
				Events.WhileList[Registred] = true
				while Events.WhileList[Registred] do
					task.wait(1)
					TIME -= 1
					if TIME > 0 then
						NewEvent.Text = Name .. " (x" .. boost .. " " .. event_type .. "): " .. ClientDataStorage.FormatTime(TIME)
					else
						NewEvent:Destroy()
						Name = nil
						boost = nil
						event_type = nil
						TIME = nil
						Events.WhileList[Registred] = nil
						break
					end
				end
			end)
		end
	end
	local conn 
	conn = RegisterEventOnClient.OnClientEvent:Connect(function(event_data)
		local NewEvent = EventTemplate:Clone()
		NewEvent.Parent = EventTemplate.Parent
		local Name = event_data[1]
		local boost = event_data[2]
		local event_type = event_data[3]
		local TIME = event_data[4]
		NewEvent.Name = Name
		NewEvent.Text = Name .. " (x" .. boost .. " " .. event_type .. "): " .. ClientDataStorage.FormatTime(TIME)
		NewEvent.Visible = true
		task.spawn(function()
			local Registred = Events.Whilest + 1
			Events.Whilest = Registred
			Events.WhileList[Registred] = true
			while Events.WhileList[Registred] do
				task.wait(1)
				TIME -= 1
				if TIME > 0 then
					NewEvent.Text = Name .. " (x" .. boost .. " " .. event_type .. "): " .. ClientDataStorage.FormatTime(TIME)
				else
					NewEvent:Destroy()
					Name = nil
					boost = nil
					event_type = nil
					TIME = nil
					Events.WhileList[Registred] = nil
					break
				end
			end
		end)
	end)
end

function Events:Stop()
	for _, connection in Events.Connections do
		connection:Disconnect()
	end
	Events.Connections = {}
	if #Events.WhileList > 0 then
		for _, v in Events.WhileList do
			v = nil
		end
		Events.WhileList = {}
	end
end

return Events;