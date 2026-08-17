local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer

local Events = ReplicatedStorage:WaitForChild("Events")
local EffectGuiStorage = ReplicatedStorage:WaitForChild("EffectGuiStorage")
local PlayEffectEvent = Events:WaitForChild("PlayEffect")

local GUI_REMOTE = "EffectGui"
local SOUND_FOLDER = "LocalSoundStorage"
local HOLDER_NAME = "Debris"
local DEFAULT_DURATION = 3
local WAIT_TIMEOUT = 60

local PlayEffects = {};
PlayEffects.Connections = {};

local function GetSoundFolder()
	return SoundService:FindFirstChild(SOUND_FOLDER)
end

local function PlayLocalSound(name: string)
	if type(name) ~= "string" or name == "" then
		return
	end

	local folder = GetSoundFolder()
	local template = folder and folder:FindFirstChild(name)
	if not template or not template:IsA("Sound") then
		return
	end

	local sound = template:Clone()
	sound.Name = name .. "_Instance"
	sound.Looped = false
	sound.PlayOnRemove = false
	sound.Parent = SoundService
	sound:Play()

	Debris:AddItem(sound, math.max(sound.TimeLength, 1) + 0.3)
end

local function ShowGui(name: string, duration: number)
	if type(name) ~= "string" or name == "" then
		return
	end

	local template = EffectGuiStorage:FindFirstChild(name)
	if not template or not template:IsA("GuiObject") then
		return
	end

	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	local holder = playerGui and playerGui:FindFirstChild(HOLDER_NAME)
	if not holder then
		return
	end

	local clone = template:Clone()
	clone.Visible = true
	clone.Parent = holder

	Debris:AddItem(clone, duration)
end

function PlayEffects:Init()
	local conn = PlayEffectEvent.OnClientEvent:Connect(function(sound, spawn_at, scale)
		local folder = GetSoundFolder()
		local template = folder and folder:FindFirstChild(sound .. "_Sound")
		if not template or not template:IsA("Sound") then
			return
		end

		local new = template:Clone()

		local part = Instance.new("Part")
		part.Name = "EffectSoundHolder"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.Position = spawn_at
		part.Parent = workspace

		new.RollOffMaxDistance *= scale
		new.Parent = part
		new:Play()

		Debris:AddItem(part, new.TimeLength + .1)
	end)

	table.insert(self.Connections, conn)

	task.spawn(function()
		local remote = Events:WaitForChild(GUI_REMOTE, WAIT_TIMEOUT)
		if not remote or not remote:IsA("RemoteEvent") then
			return
		end

		local guiConn = remote.OnClientEvent:Connect(function(guiName, soundName, duration)
			local lifetime = tonumber(duration) or DEFAULT_DURATION

			ShowGui(guiName, lifetime)
			PlayLocalSound(soundName)
		end)

		table.insert(self.Connections, guiConn)
	end)
end

function PlayEffects:Stop()
	for _, conn in self.Connections do
		if typeof(conn) == "RBXScriptConnection" and conn.Connected then
			conn:Disconnect()
		end
	end
	self.Connections = {}
end

return PlayEffects;