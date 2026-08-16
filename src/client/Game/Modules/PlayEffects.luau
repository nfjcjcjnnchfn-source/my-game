local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Events = ReplicatedStorage:WaitForChild("Events")
local PlayEffectEvent = Events:WaitForChild("PlayEffect")

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local PlayEffects = {};
PlayEffects.Connections = {};

function PlayEffects:Init()
	local conn
	conn = PlayEffectEvent.OnClientEvent:Connect(function(sound: string, spawn_at: Vector3, scale: number)
		local Sound = LocalSoundStorage:FindFirstChild(sound .. "_Sound")
		if Sound then
			local new = Sound:Clone()
			local new_part = Instance.new("Part", workspace)
			new_part.Anchored = true
			new_part.CanCollide = false
			new_part.CanQuery = false
			new_part.CanTouch = false
			new_part.Transparency = 1
			new_part.Size = Vector3.new(1, 1, 1)
			new_part.Position = spawn_at
			new.Parent = new_part
			new.RollOffMaxDistance *= scale
			new:Play()
			Debris:AddItem(new, new.TimeLength+.1)
		end
	end)
	table.insert(PlayEffects.Connections, conn)
end

function PlayEffects:Stop()
	for _, conn in PlayEffects.Connections do
		conn:Disconnect()
	end
	PlayEffects.Connections = {}
end

return PlayEffects;