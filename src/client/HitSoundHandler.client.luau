local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Player = Players.LocalPlayer

local CombatEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Combat")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local ROLLOFF_MIN = 15
local ROLLOFF_MAX = 260
local LISTENER_TIMEOUT = 15

local Channels = {
	{ Remote = "HitSound", Sound = "Hit_Sound", MinInterval = 0.06 },
	{ Remote = "PunchSound", Sound = "Punch_Sound", MinInterval = 0.05 },
}

local function BindListener(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", LISTENER_TIMEOUT)
	if not root then
		return
	end

	pcall(function()
		SoundService:SetListener(Enum.ListenerType.ObjectPosition, root)
	end)
end

if Player.Character then
	task.spawn(BindListener, Player.Character)
end

Player.CharacterAdded:Connect(function(character)
	task.spawn(BindListener, character)
end)

local function Play(template: Sound, position: any)
	local sound = template:Clone()
	sound.Name = template.Name .. "_Instance"
	sound.Looped = false
	sound.PlayOnRemove = false

	local lifetime = (sound.TimeLength > 0 and sound.TimeLength + 0.5) or 3

	if typeof(position) == "Vector3" then
		local holder = Instance.new("Part")
		holder.Name = "SoundHolder"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.new(1, 1, 1)
		holder.Position = position
		holder.Parent = workspace

		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = ROLLOFF_MIN
		sound.RollOffMaxDistance = ROLLOFF_MAX
		sound.Parent = holder

		Debris:AddItem(holder, lifetime)
	else
		sound.Parent = SoundService
		Debris:AddItem(sound, lifetime)
	end

	sound:Play()
end

for _, channel in Channels do
	task.spawn(function()
		local template = LocalSoundStorage:WaitForChild(channel.Sound, 30)
		if not template or not template:IsA("Sound") then
			return
		end

		local remote = CombatEvents:WaitForChild(channel.Remote, 60)
		if not remote or not remote:IsA("RemoteEvent") then
			return
		end

		local lastPlay = 0

		remote.OnClientEvent:Connect(function(position)
			local now = os.clock()
			if now - lastPlay < channel.MinInterval then
				return
			end
			lastPlay = now

			Play(template, position)
		end)
	end)
end