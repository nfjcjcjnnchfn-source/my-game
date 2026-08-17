local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Events = ReplicatedStorage:WaitForChild("Events")
local CombatEvents = Events:WaitForChild("Combat")
local HitSoundRemote = CombatEvents:WaitForChild("HitSound")

local MIN_INTERVAL = 0.06
local HEAR_RANGE = 120

local LastPlayed = {};

Players.PlayerRemoving:Connect(function(plr)
	LastPlayed[plr.UserId] = nil;
end)

local function Allowed(plr: Player, now: number): boolean
	local last = LastPlayed[plr.UserId];
	if last and (now - last) < MIN_INTERVAL then
		return false
	end
	LastPlayed[plr.UserId] = now;
	return true
end

return function(plr: Player?, position: Vector3?)
	local now = os.clock();

	if not position then
		if plr and plr.Parent and Allowed(plr, now) then
			HitSoundRemote:FireClient(plr, nil);
		end
		return
	end

	local rangeSq = HEAR_RANGE * HEAR_RANGE;

	for _, listener in Players:GetPlayers() do
		if not listener.Parent then continue end

		local isSource = (listener == plr);

		if not isSource then
			local char = listener.Character;
			local root = char and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart"));
			if not root then continue end
			if (root.Position - position).Magnitude ^ 2 > rangeSq then continue end
		end

		if Allowed(listener, now) then
			HitSoundRemote:FireClient(listener, position);
		end
	end
end