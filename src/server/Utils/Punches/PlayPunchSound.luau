local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Utils = ServerScriptService:WaitForChild("Utils")
local NpcUtils = Utils:WaitForChild("Npc")
local Events = ReplicatedStorage:WaitForChild("Events")
local CombatEvents = Events:WaitForChild("Combat")

local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))

local REMOTE_NAME = "PunchSound"

local function GetRemote(): RemoteEvent
	local remote = CombatEvents:FindFirstChild(REMOTE_NAME)
	if not remote or not remote:IsA("RemoteEvent") then
		if remote then
			remote:Destroy()
		end
		remote = Instance.new("RemoteEvent")
		remote.Name = REMOTE_NAME
		remote.Parent = CombatEvents
	end
	return remote
end

local Remote = GetRemote()

local LastPlayed = {};

Players.PlayerRemoving:Connect(function(plr)
	LastPlayed[plr.UserId] = nil;
end)

return function(position: Vector3?)
	if not position then return end

	local punch = NpcConfig.Punch;
	local range = punch.SwingRange or 140;
	local interval = punch.SwingInterval or 0.05;
	local rangeSq = range * range;
	local now = os.clock();

	for _, listener in Players:GetPlayers() do
		if not listener.Parent then continue end

		local char = listener.Character;
		local root = char and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart"));
		if not root then continue end
		if (root.Position - position).Magnitude ^ 2 > rangeSq then continue end

		local last = LastPlayed[listener.UserId];
		if last and (now - last) < interval then continue end

		LastPlayed[listener.UserId] = now;
		Remote:FireClient(listener, position);
	end
end