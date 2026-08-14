local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Events = ReplicatedStorage:WaitForChild("Events")
local CombatEvents = Events:WaitForChild("Combat")
local HitSoundRemote = CombatEvents:WaitForChild("HitSound")

local MIN_INTERVAL = 0.08
local LastPlayed = {};

Players.PlayerRemoving:Connect(function(plr)
	LastPlayed[plr.UserId] = nil;
end)

return function(plr: Player, position: Vector3?)
	if not plr or not plr.Parent then return end

	local now = os.clock()
	local last = LastPlayed[plr.UserId]
	if last and (now - last) < MIN_INTERVAL then
		return
	end
	LastPlayed[plr.UserId] = now

	HitSoundRemote:FireClient(plr, position)
end