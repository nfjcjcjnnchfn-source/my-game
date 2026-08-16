local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = ReplicatedStorage:WaitForChild("Events")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local CreateXpGuiFunc = require(Client:WaitForChild("createXpGuiFunc"))

local p = {};
p.Connections = {};

function p:Init()
	local conn
	conn = Events:WaitForChild("P").OnClientEvent:Connect(function(tp, nb)
		CreateXpGuiFunc(tp, nb)
	end)
	table.insert(p.Connections, conn)
end

function p:Stop()
	for _, conn in pairs(p.Connections) do
		conn:Disconnect()
	end
	p.Connections = {}
end

return p;