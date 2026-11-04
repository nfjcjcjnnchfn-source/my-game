local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local musicUpdate = remotes:FindFirstChild("MusicUpdate")
if not musicUpdate then
	musicUpdate = Instance.new("RemoteEvent")
	musicUpdate.Name = "MusicUpdate"
	musicUpdate.Parent = remotes
end

local musicState = remotes:FindFirstChild("MusicState")
if not musicState then
	musicState = Instance.new("RemoteFunction")
	musicState.Name = "MusicState"
	musicState.Parent = remotes
end

local playlist = {
	"rbxassetid://84332779922332",
	"rbxassetid://139044282127135",
	"rbxassetid://79768479685709",
	"rbxassetid://73781540251500",
	"rbxassetid://132889375183874",
	"rbxassetid://110267905202217",
	"rbxassetid://86074362692021",
	"rbxassetid://74919146474579",
	"rbxassetid://123172881850235",
	"rbxassetid://108801616802627",
	"rbxassetid://125084851789324",
	"rbxassetid://87318326612466",
	"rbxassetid://135573334308278",
	"rbxassetid://70956285319495",
	"rbxassetid://109602106063852",
	"rbxassetid://112276725096004",
	"rbxassetid://95723863309292",
	"rbxassetid://119571816896518",
	"rbxassetid://139478107668681",
	"rbxassetid://129037968266004",
	"rbxassetid://135158704920839",
	"rbxassetid://121834444036626",
	"rbxassetid://84069751780500",
	"rbxassetid://80862471138660",
	"rbxassetid://132012369081912",
	"rbxassetid://77974562990190",
	"rbxassetid://117446404031005",
	"rbxassetid://123985101409436",
	"rbxassetid://124269083626207",
	"rbxassetid://97141930728278",
	"rbxassetid://75801274837288",
}

local firstFadeTime = 1.5
local fadeTime = 0.5
local loadTimeout = 8

local probe = Instance.new("Sound")
probe.Name = "MusicProbe"
probe.Parent = SoundService

local currentTrack = nil
local recentIds = {}

local function isRecent(id)
	for _, value in ipairs(recentIds) do
		if value == id then
			return true
		end
	end
	return false
end

local function pushRecent(id)
	recentIds[#recentIds + 1] = id
	while #recentIds > 2 do
		table.remove(recentIds, 1)
	end
end

local function pickTrack()
	if #playlist <= 1 then
		return playlist[1]
	end
	local id
	repeat
		id = playlist[math.random(1, #playlist)]
	until not isRecent(id)
	return id
end

local function getLength(id)
	probe.SoundId = id
	local elapsed = 0
	while (not probe.IsLoaded or probe.TimeLength <= 0) and elapsed < loadTimeout do
		task.wait(0.25)
		elapsed += 0.25
	end
	return probe.TimeLength
end

musicState.OnServerInvoke = function()
	return currentTrack
end

Players.PlayerAdded:Connect(function(player)
	if currentTrack then
		musicUpdate:FireClient(player, currentTrack)
	end
end)

task.spawn(function()
	local first = true
	while true do
		local id = pickTrack()
		local length = getLength(id)
		if length and length > 0 then
			pushRecent(id)
			currentTrack = {
				soundId = id,
				startTime = workspace:GetServerTimeNow(),
				length = length,
				fadeIn = first and firstFadeTime or fadeTime,
				fadeOut = fadeTime,
			}
			first = false
			musicUpdate:FireAllClients(currentTrack)
			task.wait(length)
		else
			task.wait(0.25)
		end
	end
end)