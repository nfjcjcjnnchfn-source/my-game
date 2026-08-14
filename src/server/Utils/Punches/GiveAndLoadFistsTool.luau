local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Items = ServerStorage:WaitForChild("Items")
local Combats = Items:WaitForChild("Combats")
local Utils = ServerScriptService:WaitForChild("Utils")
local PunchesUtils = Utils:WaitForChild("Punches")

local ProcessPunch = require(PunchesUtils:WaitForChild("ProcessPunch"))
local PlayEquipAura = require(PunchesUtils:WaitForChild("PlayEquipAura"))
local StopEquipAura = require(PunchesUtils:WaitForChild("StopEquipAura"))

local conns = {};
local CdList = {};

local function HandleFists(plr: Player, tool: Tool)
	local newconn
	local equip_conn
	local remove_conn
	newconn = tool.Activated:Connect(function()
		if CdList[plr.UserId] then return end
		CdList[plr.UserId] = true
		task.delay(0.47, function()
			CdList[plr.UserId] = nil
		end)
		ProcessPunch(plr)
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
	local tool = Combats:WaitForChild("Fists"):Clone();
	tool.Parent = plr.Backpack;
	tool.Enabled = true;
	HandleFists(plr, tool)
end