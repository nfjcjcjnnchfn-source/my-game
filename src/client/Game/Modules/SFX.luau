local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local me = Players.LocalPlayer

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local Settings = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Settings")
local Toggle = Settings:WaitForChild("SFX")

local GATE_ATTRIBUTE = "LoadingActive"

local PROTECTED = {
	Music_Sound = true,
}

local SFX = {}
SFX.__index = SFX

local baseline = {}
local bonds = {}
local settingOff = false

local function gated()
	return me:GetAttribute(GATE_ATTRIBUTE) == true
end

local function silenced()
	return settingOff or gated()
end

local function manages(inst)
	return inst:IsA("Sound") and not PROTECTED[inst.Name]
end

local function capture(sound)
	if baseline[sound] == nil then
		baseline[sound] = sound.Volume
	end
	sound.Volume = silenced() and 0 or baseline[sound]
end

local function apply()
	local silence = silenced()
	for sound, stored in baseline do
		if sound.Parent then
			sound.Volume = silence and 0 or stored
		else
			baseline[sound] = nil
		end
	end
end

function SFX:Init()
	if next(bonds) then
		return
	end

	settingOff = false

	for _, inst in LocalSoundStorage:GetDescendants() do
		if manages(inst) then
			capture(inst)
		end
	end

	bonds.added = LocalSoundStorage.DescendantAdded:Connect(function(inst)
		if manages(inst) then
			capture(inst)
		end
	end)

	bonds.removed = LocalSoundStorage.DescendantRemoving:Connect(function(inst)
		baseline[inst] = nil
	end)

	bonds.toggle = Toggle.OnClientEvent:Connect(function(enabledFlag: boolean)
		settingOff = not enabledFlag
		apply()
	end)

	bonds.gate = me:GetAttributeChangedSignal(GATE_ATTRIBUTE):Connect(apply)

	apply()
end

function SFX:Stop()
	for _, bond in bonds do
		bond:Disconnect()
	end
	table.clear(bonds)

	for sound, stored in baseline do
		if sound.Parent then
			sound.Volume = stored
		end
	end
	table.clear(baseline)
	settingOff = false
end

return SFX