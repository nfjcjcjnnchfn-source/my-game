local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = ServerScriptService:WaitForChild("Game")
local Utils = ServerScriptService:WaitForChild("Utils")
local PlayersModule = Game:WaitForChild("Players")
local BloodlineUtils = Utils:WaitForChild("Bloodline")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local HiddenStats = require(PlayersModule:WaitForChild("HiddenStats"))
local RefreshCombatStats = require(BloodlineUtils:WaitForChild("RefreshCombatStats"))
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

local FOLDER_NAME = "Bloodline"
local REMOTE_NAME = "SelectRace"
local MIN_INTERVAL = 0.5

local RaceSelect = {}

local Started = false
local LastRequest = {}

local function GetRemote(): RemoteEvent
	local events = ReplicatedStorage:FindFirstChild("Events")
	if not events then
		events = Instance.new("Folder")
		events.Name = "Events"
		events.Parent = ReplicatedStorage
	end

	local folder = events:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = events
	end

	local remote = folder:FindFirstChild(REMOTE_NAME)
	if not remote or not remote:IsA("RemoteEvent") then
		if remote then
			remote:Destroy()
		end
		remote = Instance.new("RemoteEvent")
		remote.Name = REMOTE_NAME
		remote.Parent = folder
	end

	return remote
end

local function Allowed(plr: Player): boolean
	local now = os.clock()
	local last = LastRequest[plr.UserId]

	if last and (now - last) < MIN_INTERVAL then
		return false
	end

	LastRequest[plr.UserId] = now
	return true
end

function RaceSelect.Init()
	if Started then
		return
	end
	Started = true

	local remote = GetRemote()

	remote.OnServerEvent:Connect(function(plr: Player, race: any)
		if not plr or not plr.Parent then
			return
		end
		if plr:GetAttribute("DataLoaded") ~= true then
			return
		end
		if not Allowed(plr) then
			return
		end

		local target = BloodlineData.GetRace(race)
		if not target then
			return
		end

		local state = HiddenStats.SetRace(plr, target)
		if not state then
			return
		end

		RefreshCombatStats(plr)
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(plr)
		LastRequest[plr.UserId] = nil
	end)
end

return RaceSelect