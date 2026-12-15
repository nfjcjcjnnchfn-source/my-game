--!strict

local players = game:GetService("Players")

local VoiceService = {}

local inputs: { [Player]: AudioDeviceInput } = {}
local mixer: AudioFader? = nil

local function connect(source: Instance, target: Instance)
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = target
	wire.Parent = source
end

local function onPlayerAdded(player: Player)
	if inputs[player] or not mixer then
		return
	end

	local input = Instance.new("AudioDeviceInput")
	input.Name = "VoiceInput"
	input.Player = player
	input.Parent = player
	connect(input, mixer)
	inputs[player] = input

	VoiceService.setGlobal(player)
end

local function onPlayerRemoving(player: Player)
	local input = inputs[player]
	if input then
		inputs[player] = nil
		input:Destroy()
	end
end

function VoiceService.setGlobal(player: Player)
	local input = inputs[player]
	if not input then
		return
	end
	input.AccessType = Enum.AccessModifierType.Deny
	input:SetUserIdAccessList({ player.UserId })
end

function VoiceService.setChannel(player: Player, userIds: { number })
	local input = inputs[player]
	if not input then
		return
	end

	local allowed = table.create(#userIds)
	for _, userId in userIds do
		if userId ~= player.UserId then
			table.insert(allowed, userId)
		end
	end

	input.AccessType = Enum.AccessModifierType.Allow
	input:SetUserIdAccessList(allowed)
end

function VoiceService.setMuted(player: Player, muted: boolean)
	local input = inputs[player]
	if input then
		input.Muted = muted
	end
end

function VoiceService.start()
	local folder = workspace:FindFirstChild("Voice")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Voice"
		folder.Parent = workspace
	end

	local fader = Instance.new("AudioFader")
	fader.Name = "VoiceMixer"
	fader.Parent = folder

	local output = Instance.new("AudioDeviceOutput")
	output.Name = "VoiceOutput"
	output.Parent = folder

	connect(fader, output)
	mixer = fader

	players.PlayerAdded:Connect(onPlayerAdded)
	players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return VoiceService
