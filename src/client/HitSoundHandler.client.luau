local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local HitSoundRemote = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Combat"):WaitForChild("HitSound")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local Template = LocalSoundStorage:WaitForChild("Hit_Sound")

local MIN_INTERVAL = 0.06
local ROLLOFF_MAX = 90

local LastPlay = 0

HitSoundRemote.OnClientEvent:Connect(function(position)
	local now = os.clock()
	if now - LastPlay < MIN_INTERVAL then return end
	LastPlay = now

	local sound = Template:Clone()
	sound.Name = "Hit_Sound_Instance"

	local lifetime = (sound.TimeLength > 0 and sound.TimeLength + 0.5) or 3

	if typeof(position) == "Vector3" then

		local holder = Instance.new("Part")
		holder.Name = "HitSoundHolder"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.new(1, 1, 1)
		holder.Position = position
		holder.Parent = workspace

		sound.RollOffMaxDistance = ROLLOFF_MAX
		sound.Parent = holder

		Debris:AddItem(holder, lifetime)
	else
		sound.Parent = SoundService
		Debris:AddItem(sound, lifetime)
	end

	sound:Play()
end)