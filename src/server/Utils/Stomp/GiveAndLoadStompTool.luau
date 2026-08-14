local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Items = ServerStorage:WaitForChild("Items")
local Combats = Items:WaitForChild("Combats")
local Utils = ServerScriptService:WaitForChild("Utils")
local StompUtils = Utils:WaitForChild("Stomp")

local ProcessStomp = require(StompUtils:WaitForChild("ProcessStomp"))
local PlayEquipAura = require(StompUtils:WaitForChild("PlayEquipAura"))
local StopEquipAura = require(StompUtils:WaitForChild("StopEquipAura"))

local conns = {};
local CdList = {};

local function HandleStomp(plr: Player, tool: Tool)
	local newconn
	local equip_conn
	local remove_conn
	newconn = tool.Activated:Connect(function()
		if CdList[plr.UserId] then return end
		CdList[plr.UserId] = true
		task.delay(0.68, function()
			CdList[plr.UserId] = nil
		end)
		ProcessStomp(plr)
	end)
	equip_conn = tool.Equipped:Connect(function()
		PlayEquipAura(plr)
	end)
	remove_conn = tool.Unequipped:Connect(function()
		StopEquipAura(plr)
	end)
	if not conns[plr.UserId] then
		conns[plr.UserId] = {};
	end
	table.insert(conns[plr.UserId], newconn)
	table.insert(conns[plr.UserId], equip_conn)
	table.insert(conns[plr.UserId], remove_conn)
end

return function(plr: Player)
	if conns[plr.UserId] then
		for _, conn in conns[plr.UserId] do
			conn:Disconnect()
			conn = nil
		end
	end
	local char = plr.Character or plr.CharacterAdded:Wait();
	local hum = char:WaitForChild("Humanoid");
	local tool = Combats:WaitForChild("Stomp"):Clone();
	tool.Parent = plr.Backpack;
	tool.Enabled = true;
	HandleStomp(plr, tool)
end