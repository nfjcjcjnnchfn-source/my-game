
print("[RaceServer] BUILD 2026-06-03.1")
local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage       = game:GetService("ServerStorage")
local CollectionService   = game:GetService("CollectionService")
local PhysicsService      = game:GetService("PhysicsService")
local DataStoreService    = game:GetService("DataStoreService")

local RaceConfig  = require(ReplicatedStorage:WaitForChild("RaceConfig"))
local RaceUtil    = require(ReplicatedStorage:WaitForChild("RaceUtil"))
local TrackConfig = require(ReplicatedStorage:WaitForChild("TrackConfig"))

local PHASE_INTERMISSION = RaceConfig.PHASE.INTERMISSION
local PHASE_GATE_PICK    = RaceConfig.PHASE.GATE_PICK
local PHASE_COUNTDOWN    = RaceConfig.PHASE.COUNTDOWN
local PHASE_RACING       = RaceConfig.PHASE.RACING
local PHASE_GRACE_PERIOD = RaceConfig.PHASE.GRACE_PERIOD
local PHASE_FINISHED     = RaceConfig.PHASE.FINISHED

local function EnsureRemotes()
	local folder = ReplicatedStorage:FindFirstChild("RaceRemotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RaceRemotes"
		folder.Parent = ReplicatedStorage
	end

	local oldSpawnBike = folder:FindFirstChild("SpawnBike")
	if oldSpawnBike then
		oldSpawnBike:Destroy()
		print("[MX-DEBUG] Removed legacy SpawnBike remote")
	end

	local eventsCreated, functionsCreated = 0, 0

	local unreliableSet = {}
	for _, name in ipairs(RaceConfig.REMOTES_UNRELIABLE or {}) do
		unreliableSet[name] = true
	end

	for _, name in ipairs(RaceConfig.REMOTES) do
		if name == "SpawnBike" then continue end
		local desiredClass = unreliableSet[name] and "UnreliableRemoteEvent" or "RemoteEvent"
		local existing = folder:FindFirstChild(name)
		if existing and not existing:IsA(desiredClass) then
			print(string.format("[RaceServer] Recreating remote %s as %s (was %s)",
				name, desiredClass, existing.ClassName))
			existing:Destroy()
			existing = nil
		end
		if not existing then
			local r = Instance.new(desiredClass)
			r.Name, r.Parent = name, folder
			eventsCreated += 1
		end
	end
	for _, name in ipairs(RaceConfig.REMOTE_FUNCTIONS) do
		if not folder:FindFirstChild(name) then
			local r = Instance.new("RemoteFunction")
			r.Name, r.Parent = name, folder
			functionsCreated += 1
		end
	end

	print(string.format("[RaceServer] Remotes ready | Created: %d events, %d functions | Total: %d",
		eventsCreated, functionsCreated, #folder:GetChildren()))
	return folder
end

local RemotesFolder = EnsureRemotes()
local function GetRemote(name) return RemotesFolder:WaitForChild(name) end

local JoinRaceEvent     = GetRemote("JoinRace")
local LeaveRaceEvent    = GetRemote("LeaveRace")
local SelectGateEvent   = GetRemote("SelectGate")
local RetryRaceEvent    = GetRemote("RetryRace")
local RaceStateUpdate   = GetRemote("RaceStateUpdate")
local CountdownUpdate   = GetRemote("CountdownUpdate")
local LapUpdate         = GetRemote("LapUpdate")
local PositionUpdate    = GetRemote("PositionUpdate")
local PenaltyNotify     = GetRemote("PenaltyNotify")
local RaceFinishedEvent = GetRemote("RaceFinished")
local SpectateRequest   = GetRemote("SpectateRequest")
local SpectateUpdate    = GetRemote("SpectateUpdate")
local GateDropped       = GetRemote("GateDropped")
local AdminCommand      = GetRemote("AdminCommand")
local AdminLog          = GetRemote("AdminLog")
local RacePhaseUpdate   = GetRemote("RacePhaseUpdate")
local LastLapNotify     = GetRemote("LastLapNotify")
local FalseStartNotify  = GetRemote("FalseStartNotify")
local CutWarning        = GetRemote("CutWarning")
local DNFNotify         = GetRemote("DNFNotify")
local RaceListUpdate    = GetRemote("RaceListUpdate")
local VisibilityUpdate  = GetRemote("VisibilityUpdate")
local PersonalBestNotify = GetRemote("PersonalBestNotify")
local RaceAnnounce       = GetRemote("RaceAnnounce")
local RaceAnnounceClose  = GetRemote("RaceAnnounceClose")
local HostCommand        = GetRemote("HostCommand")

local RequestRaceList     = GetRemote("RequestRaceList")
local RequestStats        = GetRemote("RequestStats")
local RequestHostRace     = GetRemote("RequestHostRace")
local RequestGateSlots    = GetRemote("RequestGateSlots")
local RequestRaceState    = GetRemote("RequestRaceState")
local RequestGlobalLB     = GetRemote("RequestGlobalLeaderboard")
local RequestTrackRecords = GetRemote("RequestTrackRecords")
local HasGamepassFunc     = GetRemote("HasGamepass")
local GamepassPurchasedEvent = GetRemote("GamepassPurchased")
local MarketplaceService = game:GetService("MarketplaceService")

local ActiveRaces       = {}
local PlayerRaceMap     = {}
local PlayerSpectateMap = {}
local _gateSlotHomeCache = {}
local LastServerTrackId = nil

local PLAYER_SPAWN_OFFSET      = 16
local PLAYER_SPAWN_Y_OFFSET    = 5
local ZONE_HIGHLIGHT_SIZE      = Vector3.new(6, 8, 12)
local ZONE_HIGHLIGHT_OFFSET_Z  = 4
local ZONE_HIGHLIGHT_OFFSET_Y  = 3
local ZONE_HALF_X              = ZONE_HIGHLIGHT_SIZE.X / 2
local ZONE_HALF_Z              = ZONE_HIGHLIGHT_SIZE.Z / 2
local VALIDATION_GRACE_SECONDS = 2

local RaceAdminModule = require(ServerScriptService:WaitForChild("RaceAdmin"))

local RaceDataStoreModule
pcall(function() RaceDataStoreModule = require(ServerScriptService:WaitForChild("RaceDataStore", 5)) end)
print("[MX-DEBUG] RaceAdmin module: loaded (hard required)")
print("[MX-DEBUG] RaceDataStore module:", RaceDataStoreModule and "loaded" or "NOT FOUND")

local RaceRateLimit = require(ServerScriptService:WaitForChild("RaceRateLimit"))

local function RateLimit(player, name)
	local cfg = RaceConfig.RATE_LIMITS and RaceConfig.RATE_LIMITS[name]
	if not cfg then return true end
	return RaceRateLimit.Allow(player, name, cfg.rate, cfg.burst)
end

local GetPlayerById, GetRacerPlayers, GetAllRacePlayers
local BroadcastToRacers, BroadcastToAll, BroadcastState, BroadcastRaceList, NotifyAll
local AddRacer, RemoveRacer, AddSpectator, RemoveSpectator
local SelectGateSlot, AutoAssignGates, HandleOverflow
local LockRacersOnGates, UnlockRacers
local ConnectCheckpoints, DisconnectCheckpoints
local CalculatePositions, StartPositionUpdates, StopPositionUpdates, StartVehicleAudit, StopVehicleAudit
local OnPlayerFinished, TriggerDNF, StartGraceTimer, HandleRetry
local EndRace, GenerateResults, SaveRaceStats, CleanupRace
local SetPhase, StartIntermission, StartGateSelect, StartCountdown
local DropGates, ResetGates, BeginRacing, SetVisibilityGroups, SetGateRaceActive
local SpawnServerRace, StartAutoRaceLoop
local CreateGateHighlight, RemoveGateHighlight, DestroyAllHighlights
local DestroyRaceBike
local StartGateZoneMonitor
local GetPlayerSpawnCFrame, GetZoneCFrame, IsPlayerInZone, ValidateRacersAtGates
local CancelRace, AllRacersDNF, AllRacersFinishedOrDNF
local TeleportToExitSpawn, TeleportToPart, TeleportToCFrame
-- Forward-declared so the pre-race death handler (defined above them) can
-- put a respawning racer back on their gate.
local SpawnAerialBike, LockRacerOnGate

local function _GATEDBG(tag, race, slotIdx)
	local parts = race and race._gateSlotParts
	local p = parts and slotIdx and parts[slotIdx]
	if not p then
		print(string.format("[GATE-DBG] t=%.3f %s race=%s slotIdx=%s part=NIL",
			os.clock(), tag, race and race.RaceId or "?", tostring(slotIdx)))
		return
	end
	local gsf = workspace:FindFirstChild("GateSlots", true)
	print(string.format("[GATE-DBG] t=%.3f %s race=%s slotIdx=%s name=%s Y=%.2f anchored=%s underGateSlots=%s path=%s",
		os.clock(), tag, race.RaceId, tostring(slotIdx), p.Name, p.Position.Y,
		tostring(p.Anchored), tostring(gsf and p:IsDescendantOf(gsf) or false),
		p:GetFullName()))
end

local function CreateRace(hostType, hostPlayerId, trackId, settings)
	print(string.format("[GATE-DBG] canary CreateRace t=%.3f track=%s", os.clock(), tostring(trackId)))
	local track = TrackConfig.GetTrack(trackId)
	if not track then
		warn("[RaceServer] Cannot create race — invalid track ID: " .. tostring(trackId))
		return nil
	end

	local raceId = RaceUtil.GenerateRaceId(hostType)
	local race = RaceConfig.NewRaceInstance(raceId, hostType, hostPlayerId, trackId)

	race.LapCount = math.clamp(settings.Laps or track.DefaultLaps,
		RaceConfig.LIMITS.MIN_LAPS, math.min(RaceConfig.LIMITS.MAX_LAPS, track.MaxLaps))
	race.MaxRacers = math.clamp(settings.MaxRacers or track.MaxRacers,
		RaceConfig.LIMITS.MIN_RACERS, math.min(RaceConfig.LIMITS.MAX_RACERS, track.MaxRacers))
	race.Password = settings.Password or nil
	race.TrackName = track.DisplayName
	race.BikeClass = settings.BikeClass or RaceConfig.DEFAULT_BIKE_CLASS

	for i = 1, #track.GateSlotNames do race.GateSlots[i] = nil end

	-- Compact the checkpoint list: renamed/deleted panels leave nil holes that
	-- break ipairs/# downstream (a stale last CheckpointNames entry silently
	-- disabled the finish line on 8 tracks). Missing entries are skipped loudly.
	do
		local raw = TrackConfig.ResolveCheckpoints(trackId)
		local compact = {}
		for i = 1, #track.CheckpointNames do
			if raw[i] then
				compact[#compact + 1] = raw[i]
			else
				warn(string.format("[RaceServer] %s: checkpoint %d (%s) not found in Workspace — skipped",
					trackId, i, tostring(track.CheckpointNames[i])))
			end
		end
		race._checkpointParts = compact
	end
	race._gateSlotParts   = TrackConfig.ResolveGateSlots(trackId)
	if not _gateSlotHomeCache[trackId] then
		local _homes = {}
		for _i, _slot in ipairs(race._gateSlotParts) do
			if _slot then _homes[_i] = _slot.CFrame end
		end
		_gateSlotHomeCache[trackId] = _homes
	end
	race._gateSlotHomes = _gateSlotHomeCache[trackId]
	for _i = 1, #race._gateSlotParts do _GATEDBG("race-created", race, _i) end
	race._gateModel       = TrackConfig.ResolveGateModel(trackId)
	race._startLine       = TrackConfig.ResolveStartLine(trackId)
	race._stagingArea     = TrackConfig.ResolveStagingArea(trackId)
	race._exitSpawn       = TrackConfig.ResolveExitSpawn(trackId)
	race._trackData       = track

	race._checkpointPositions = {}
	for i, cp in ipairs(race._checkpointParts) do
		if cp then race._checkpointPositions[i] = cp.Position end
	end

	-- Optional dedicated finish line (track.FinishLineName): appended as a
	-- virtual final checkpoint. The lap counts where this part sits; the real
	-- checkpoint list is free to cover every section of the track. Tracks
	-- without the field keep the old last-checkpoint-is-finish behavior.
	race._finishLinePart = TrackConfig.ResolveFinishLine(trackId)
	race._lapEntryOffset = 0
	if race._finishLinePart then
		-- track.FinishLineAfter = "<checkpoint part name>" puts the finish
		-- MID-LOOP: the riding order becomes [after+1..n, 1..after, FINISH] so
		-- checkpoints continue past the finish (blocks the finish-to-CP1 mega
		-- cut). Lap 1 still enters at the old CP1 via _lapEntryOffset. Without
		-- FinishLineAfter the finish is simply ridden last, as before.
		local parts = race._checkpointParts
		local afterName = track.FinishLineAfter
		if afterName then
			local afterIdx = nil
			for i, part in ipairs(parts) do
				if part.Name == afterName then afterIdx = i break end
			end
			if afterIdx and afterIdx < #parts then
				local rotated = {}
				for i = afterIdx + 1, #parts do rotated[#rotated + 1] = parts[i] end
				for i = 1, afterIdx do rotated[#rotated + 1] = parts[i] end
				race._checkpointParts = rotated
				parts = rotated
				race._lapEntryOffset = #rotated - afterIdx
			elseif not afterIdx then
				warn(string.format("[RaceServer] %s: FinishLineAfter '%s' not found — finish appended at end",
					trackId, tostring(afterName)))
			end
		end
		parts[#parts + 1] = race._finishLinePart
		race._checkpointPositions = {}
		for i, part in ipairs(parts) do race._checkpointPositions[i] = part.Position end
		print(string.format("[RaceServer] Finish line active for %s (virtual CP%d, lap-1 entry offset %d)",
			trackId, #parts, race._lapEntryOffset))
	end

	race._checkpointConnections = {}
	race._checkpointDebounce    = {}
	race._gateHighlights        = {}
	race._racerCount            = 0
	race._destroyed             = false

	ActiveRaces[raceId] = race

	local hostName = "SERVER"
	if hostPlayerId then
		local hp = Players:GetPlayerByUserId(hostPlayerId)
		hostName = hp and hp.Name or tostring(hostPlayerId)
	end

	print(string.format(
		"[RaceServer] Race created: %s | Track: %s (%s) | Host: %s (%s) | Laps: %d | MaxRacers: %d | CPs: %d | Gates: %d | PW: %s",
		raceId, track.DisplayName, trackId, hostName, hostType,
		race.LapCount, race.MaxRacers, #race._checkpointParts, #race._gateSlotParts,
		race.Password and "YES" or "NO"))

	BroadcastRaceList()
	return race
end

GetPlayerById = function(userId)
	local p = Players:GetPlayerByUserId(userId)
	return (p and p.Parent) and p or nil
end

GetRacerPlayers = function(race)
	local players = {}
	for userId in pairs(race.Racers) do
		local p = GetPlayerById(userId)
		if p then players[#players + 1] = p end
	end
	return players
end

GetAllRacePlayers = function(race)
	local players = GetRacerPlayers(race)
	for userId in pairs(race.Spectators) do
		local p = GetPlayerById(userId)
		if p then players[#players + 1] = p end
	end
	return players
end

BroadcastToRacers = function(race, remote, ...)
	for _, p in ipairs(GetRacerPlayers(race)) do remote:FireClient(p, ...) end
end

BroadcastToAll = function(race, remote, ...)
	for _, p in ipairs(GetAllRacePlayers(race)) do remote:FireClient(p, ...) end
end

local function GetHostName(race)
	if race.HostPlayerId then
		local h = GetPlayerById(race.HostPlayerId)
		return h and h.Name or "Player"
	end
	return "SERVER"
end

local function BuildRaceInfo(race)
	return {
		RaceId = race.RaceId, TrackId = race.TrackId, TrackName = race.TrackName,
		Phase = race.Phase, Status = race.Status, HostType = race.HostType,
		Host = GetHostName(race), Laps = race.LapCount, MaxRacers = race.MaxRacers,
		RacerCount = race._racerCount, HasPassword = race.Password ~= nil,
		BikeClass   = race.BikeClass or "open",
	}
end

-- GateSlots is sparse ({[3]=uid}); raw remotes truncate at the first nil hole,
-- so network payloads always carry a string-keyed copy.
local function PackGateSlots(race)
	local out = {}
	for slot, userId in pairs(race.GateSlots) do
		out[tostring(slot)] = userId
	end
	return out
end

BroadcastState = function(race)
	local data = BuildRaceInfo(race)
	data.SpectatorCount = RaceUtil.DictCount(race.Spectators)
	data.GateSlots = PackGateSlots(race)
	data.IsPaused = race.IsPaused
	data.HostName = data.Host
	RaceStateUpdate:FireAllClients(data)
end

BroadcastRaceList = function()
	local list = {}
	for _, race in pairs(ActiveRaces) do
		if not race._destroyed then list[#list + 1] = BuildRaceInfo(race) end
	end
	RaceListUpdate:FireAllClients(list)
end

local function AnnounceRaceIfPublic(race)
	if not race or race._announced or race._destroyed then return end
	-- Announce only once the race has at least one racer (fires from AddRacer),
	-- never on bare creation — 8 empty server races would spam everyone's screen.
	if (race._racerCount or 0) < 1 then return end
	if race.Phase ~= PHASE_INTERMISSION then return end
	if not (race.HostType == "server" or (race.HostType == "player" and race.Password == nil)) then return end
	race._announced = true
	RaceAnnounce:FireAllClients(BuildRaceInfo(race))
	print(string.format("[F4] RaceAnnounce (first racer): %s | track=%s | host=%s",
		race.RaceId, tostring(race.TrackName), GetHostName(race)))
end

NotifyAll = function(race)
	BroadcastState(race)
	BroadcastRaceList()
end

GetPlayerSpawnCFrame = function(gatePart)
	return gatePart.CFrame * CFrame.new(0, PLAYER_SPAWN_Y_OFFSET, PLAYER_SPAWN_OFFSET)
end

GetZoneCFrame = function(gatePart)
	return gatePart.CFrame * CFrame.new(0, ZONE_HIGHLIGHT_OFFSET_Y, ZONE_HIGHLIGHT_OFFSET_Z)
end

IsPlayerInZone = function(race, userId, racerData)
	if not racerData.GateSlot then return false end
	local gatePart = race._gateSlotParts[racerData.GateSlot]
	if not gatePart then return false end

	local p = GetPlayerById(userId)
	if not p or not p.Character then return false end
	local hrp = p.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local localPos = GetZoneCFrame(gatePart):PointToObjectSpace(hrp.Position)
	return math.abs(localPos.X) <= ZONE_HALF_X and math.abs(localPos.Z) <= ZONE_HALF_Z
end

local function IsPositionInSlotZone(race, hrpPos, slotNumber)
	local gatePart = race._gateSlotParts[slotNumber]
	if not gatePart then return false end
	local localPos = GetZoneCFrame(gatePart):PointToObjectSpace(hrpPos)
	return math.abs(localPos.X) <= ZONE_HALF_X and math.abs(localPos.Z) <= ZONE_HALF_Z
end

CreateGateHighlight = function(race, userId, slotNumber)
	RemoveGateHighlight(race, userId)
	local gatePart = race._gateSlotParts and race._gateSlotParts[slotNumber]
	if not gatePart then return end
	local highlight = Instance.new("Highlight")
	highlight.Name = "GateHighlight_" .. tostring(userId)
	highlight.Adornee = gatePart
	highlight.FillColor = Color3.fromRGB(0, 170, 255)
	highlight.FillTransparency = 0.65
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.OutlineTransparency = 0.2
	highlight.Parent = gatePart
	race._gateHighlights[userId] = highlight
end

RemoveGateHighlight = function(race, userId)
	local h = race._gateHighlights[userId]
	if h then
		h:Destroy()
		race._gateHighlights[userId] = nil
	end
end

DestroyAllHighlights = function(race)
	for _, h in pairs(race._gateHighlights) do
		if h then h:Destroy() end
	end
	race._gateHighlights = {}
end

local function GetSeatedBikeForPlayer(player)
	if not player or not player.Character then return nil, nil, nil end
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil, nil, humanoid end
	local seat = humanoid.SeatPart
	if not seat then return nil, nil, humanoid end
	local bikeModel = seat:FindFirstAncestorOfClass("Model")
	if bikeModel == player.Character then return nil, seat, humanoid end
	return bikeModel, seat, humanoid
end

local function ResolveBikeForPlayer(player)
	if not player then return nil, nil end
	local raceId = PlayerRaceMap[player.UserId]
	if raceId then
		local race = ActiveRaces[raceId]
		if race and not race._destroyed then
			local rd = race.Racers[player.UserId]
			if rd and rd._bikeModel and rd._bikeModel.Parent
				and rd._bikeSeat and rd._bikeSeat.Parent then
				return rd._bikeModel, rd._bikeSeat
			end
		end
	end
	local bike, seat = GetSeatedBikeForPlayer(player)
	return bike, seat
end

-- Kohl's Admin fly sets the "_KFly" attribute on the Player (server-side,
-- so it replicates reliably). Legacy Kohl's fly is client-only and gets caught
-- by the airborne audit instead.
local function IsFlyActive(p)
	if p:GetAttribute("_KFly") ~= nil then return true end
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:FindFirstChild("KFly") then return true end
	return false
end

local function FreezeBikePhysics(bikeModel)
	if not bikeModel then return end

	for _, d in ipairs(bikeModel:GetDescendants()) do
		if d:IsA("BasePart") then
			d.AssemblyLinearVelocity  = Vector3.zero
			d.AssemblyAngularVelocity = Vector3.zero
		elseif d:IsA("BodyVelocity") or d:IsA("BodyAngularVelocity")
			or d:IsA("BodyPosition") then
			-- BodyGyro (lean/steer/stabilizers) intentionally NOT zeroed: the
			-- airborne-fallback and teleport freeze paths have no restore, and the
			-- AC6 chassis writes gyro torque only once at init — a zero sticks
			-- forever and the bike can never balance again.
			pcall(function()
				if d:IsA("BodyVelocity") then d.Velocity = Vector3.zero; d.MaxForce = Vector3.zero
				elseif d:IsA("BodyAngularVelocity") then d.AngularVelocity = Vector3.zero; d.MaxTorque = Vector3.zero
				elseif d:IsA("BodyPosition") then d.MaxForce = Vector3.zero
				end
			end)
		elseif d:IsA("LinearVelocity") then
			d.VectorVelocity = Vector3.zero
		elseif d:IsA("AngularVelocity") then
			d.AngularVelocity = Vector3.zero
		elseif d:IsA("VectorForce") then
			d.Force = Vector3.zero
		end
	end
end

-- Every bike chassis clones its own "Interface" gauge into PlayerGui on the
-- SeatWeld event with NO already-exists guard, and its only cleanup runs on
-- unseat after a 0.2s wait -- which dies with the model whenever the race
-- system destroys a bike. Orphans then stack (duplicate speedometers) AND
-- satisfy SpawnAerialBike's re-arm watchdog, so a genuinely dead chassis is
-- never re-armed. Clearing them race-side beats editing 202 chassis templates.
local function ClearBikeGuis(player)
	if not player then return end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local removed = 0
	for _, gui in ipairs(pg:GetChildren()) do
		if gui:IsA("ScreenGui") and (gui.Name == "Interface" or gui.Name == "Screen") then
			gui:Destroy()
			removed += 1
		end
	end
	if removed > 0 then
		print(string.format("[MX-DEBUG] Cleared %d stale bike gui(s) for %s", removed, player.Name))
	end
end

-- Seat a rider and guarantee exactly one fresh chassis gui: wipe stale copies
-- first, then let the chassis clone its own on the SeatWeld event.
local function SeatPlayerClean(player, seat, humanoid)
	if not (seat and seat.Parent and humanoid and humanoid.Parent) then return false end
	ClearBikeGuis(player)
	local ok = pcall(function() seat:Sit(humanoid) end)
	return ok
end

-- Anchor/unanchor EVERY assembly root in the model. Anchoring only PrimaryPart
-- pins the engine block while wheels, forks and swingarm (separate assemblies
-- joined by HingeConstraints) keep simulating -- the constraint solver then
-- yanks them apart, which is the visible "bike flops" after a teleport.
local function SetBikeAnchored(bikeModel, anchored, restoreMap)
	local map = restoreMap or {}
	for _, d in ipairs(bikeModel:GetDescendants()) do
		if d:IsA("BasePart") then
			if anchored then
				map[d] = d.Anchored
				d.Anchored = true
			elseif map[d] ~= nil and d.Parent then
				d.Anchored = map[d]
			end
		end
	end
	return map
end

local function TeleportPlayerWithBike(player, targetCFrame, riseOffset, options)
	options = options or {}
	if not player or not player.Character then return false end
	local hrp = player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	riseOffset = riseOffset or 5
	local destinationCFrame = targetCFrame + Vector3.new(0, riseOffset, 0)

	local bikeModel, bikeSeat = ResolveBikeForPlayer(player)

	if not bikeModel or not bikeModel.Parent then
		hrp.CFrame = destinationCFrame
		hrp.AssemblyLinearVelocity  = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		return true
	end

	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	local wasSeated = humanoid and bikeSeat and humanoid.SeatPart == bikeSeat

	print(string.format("[MX-DEBUG] Teleporting %s WITH bike %s (seated=%s)",
		player.Name, bikeModel.Name, tostring(wasSeated)))

	local primary = bikeModel.PrimaryPart

	-- 1. Take physics authority back from the rider's client BEFORE moving.
	-- Without this, in-flight client packets (one RTT) reassert the old CFrame
	-- and snap the bike -- and the welded rider -- back to where it started.
	if primary then
		pcall(function() primary:SetNetworkOwner(nil) end)
	end

	-- 2. Dismount. Moving a bike with the SeatWeld attached carries stale
	-- chassis state to the destination (dead throttle) -- the chassis arms its
	-- drive loop from the SeatWeld event and never re-arms on a CFrame jump.
	if wasSeated and humanoid then
		humanoid.Sit = false
		local deadline = os.clock() + 0.5
		while humanoid.SeatPart and os.clock() < deadline do
			task.wait()
		end
	end

	if not bikeModel.Parent then
		-- Bike died during the dismount wait (destroy-on-join etc.): still move
		-- the player so the teleport never silently does nothing.
		hrp.CFrame = destinationCFrame
		hrp.AssemblyLinearVelocity  = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		return true
	end

	-- 3. Move both, fully anchored, with velocities cleared.
	FreezeBikePhysics(bikeModel)
	local anchorMap = SetBikeAnchored(bikeModel, true)
	bikeModel:PivotTo(destinationCFrame)
	hrp.CFrame = destinationCFrame + Vector3.new(0, 3, 0)
	hrp.AssemblyLinearVelocity  = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	-- 4. Settle + re-seat happen OFF the caller's thread: cleanup and exit
	-- teleports run this over every racer in a loop, and blocking there would
	-- stall a full race teardown by seconds per rider.
	task.spawn(function()
		-- Let the destination stream in and the assembly rebuild before
		-- releasing -- the old code unanchored inside task.defer, i.e. before a
		-- single physics frame had run, so the anchor did nothing protective.
		pcall(function() player:RequestStreamAroundAsync(destinationCFrame.Position, 2) end)
		task.wait(0.2)

		if not bikeModel.Parent then return end
		FreezeBikePhysics(bikeModel)
		SetBikeAnchored(bikeModel, false, anchorMap)

		if wasSeated and not options.skipRemount then
			local settleStart = os.clock()
			while os.clock() - settleStart < 1.5 do
				local p = bikeModel.PrimaryPart
				if os.clock() - settleStart >= 0.3 and p
					and p.AssemblyLinearVelocity.Magnitude < 2 then
					break
				end
				task.wait(0.1)
			end
			if bikeModel.Parent and bikeSeat and bikeSeat.Parent and humanoid and humanoid.Parent then
				if SeatPlayerClean(player, bikeSeat, humanoid) then
					print(string.format("[MX-DEBUG] Re-seated %s on bike %s", player.Name, bikeModel.Name))
				else
					warn(string.format("[MX-DEBUG] Re-seat failed for %s", player.Name))
				end
			end
		end

		if bikeModel.Parent and bikeModel.PrimaryPart then
			pcall(function() bikeModel.PrimaryPart:SetNetworkOwner(player) end)
		end
	end)
	return true
end

-- Checkpoint panels are ~43-stud vertical walls: their centre sits ~20 studs
-- above the dirt and their rotation faces ACROSS the track. Teleporting to the
-- raw part CFrame drops the bike from height, sideways. Ground it and face it
-- down the racing line instead.
local function GroundedCheckpointCFrame(race, cpIndex)
	local cpPart = race and race._checkpointParts and race._checkpointParts[cpIndex]
	if not cpPart then return nil end
	local origin = cpPart.Position
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { cpPart }
	local hit = workspace:Raycast(origin, Vector3.new(0, -150, 0), rp)
	local groundY = hit and hit.Position.Y or (origin.Y - cpPart.Size.Y * 0.5)
	local pos = Vector3.new(origin.X, groundY + 4, origin.Z)
	local total = #race._checkpointParts
	local nextIdx = cpIndex + 1
	if nextIdx > total then nextIdx = 1 end
	local nextPos = race._checkpointPositions and race._checkpointPositions[nextIdx]
	local face = nextPos and (nextPos - pos) or cpPart.CFrame.LookVector
	face = Vector3.new(face.X, 0, face.Z)
	face = face.Magnitude > 0.01 and face.Unit or Vector3.zAxis
	return CFrame.lookAt(pos, pos + face)
end

TeleportToPart = function(player, targetPart, yOffset)
	if not targetPart or not player or not player.Character then return end
	TeleportPlayerWithBike(player, targetPart.CFrame, yOffset or 5)
end

TeleportToCFrame = function(player, cframe)
	if not cframe or not player or not player.Character then return end
	TeleportPlayerWithBike(player, cframe, 0)
end

local function DetachCountdownGateWeld(rd)
	if not rd then return end
	if rd._countdownWelds then
		for _, _w in ipairs(rd._countdownWelds) do
			if _w and _w.Parent then _w:Destroy() end
		end
		rd._countdownWelds = nil
	end
	if rd._countdownGateWeld and rd._countdownGateWeld.Parent then
		rd._countdownGateWeld:Destroy()
	end
	rd._countdownGateWeld = nil
	if rd._countdownAnchorMap and rd._bikeModel and rd._bikeModel.Parent then
		SetBikeAnchored(rd._bikeModel, false, rd._countdownAnchorMap)
	end
	rd._countdownAnchorMap = nil
	rd._weldInFlight = nil
end

TeleportToExitSpawn = function(player, race)
	if not race or not race._exitSpawn then
		print("[MX-DEBUG] No exit spawn for race", race and race.RaceId or "?")
		return
	end

	race._exitTeleporting = race._exitTeleporting or {}
	race._exitTeleported  = race._exitTeleported  or {}
	local _telSet  = race._exitTeleporting
	local _doneSet = race._exitTeleported
	local _uid = player.UserId
	if _telSet[_uid] or _doneSet[_uid] then
		print(string.format("[MX-DEBUG] Skipping duplicate exit teleport for %s (inFlight=%s done=%s)",
			player.Name,
			tostring(_telSet[_uid] == true),
			tostring(_doneSet[_uid] == true)))
		return
	end
	_telSet[_uid] = true

	local _ok, _err = pcall(function()
		local _, seat, humanoid = GetSeatedBikeForPlayer(player)
		if humanoid then
			if seat then
				print("[MX-DEBUG] Dismounting", player.Name, "before exit teleport")
				humanoid.Sit = false
			end
			humanoid.PlatformStand = false
			pcall(function()
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end

		local _rd = race.Racers and race.Racers[player.UserId]

		if _rd then DetachCountdownGateWeld(_rd) end

		if player.Character then
			for _, _d in ipairs(player.Character:GetDescendants()) do
				if _d:IsA("BodyMover") or _d:IsA("AlignPosition") or _d:IsA("AlignOrientation") then
					_d:Destroy()
				end
			end
		end

		task.wait(0.1)

		local _spawn = race._exitSpawn
		local _hx = _spawn.Size.X * 0.5
		local _hz = _spawn.Size.Z * 0.5
		local _randX = (math.random() * 2 - 1) * _hx
		local _randZ = (math.random() * 2 - 1) * _hz
		local _yClearance = (_spawn.Size.Y * 0.5) + 3
		local _exitCF = _spawn.CFrame * CFrame.new(_randX, _yClearance, _randZ)

		local _hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if _hrp then
			_hrp.CFrame = _exitCF + Vector3.new(0, 6, 0)
			_hrp.AssemblyLinearVelocity  = Vector3.zero
			_hrp.AssemblyAngularVelocity = Vector3.zero
		end

		if _rd and _rd._bikeModel and _rd._bikeModel.Parent and _rd._bikeModel:GetAttribute("MX_RaceBike") then
			_rd._bikeModel:PivotTo(CFrame.new(0, 10000, 0))
			print(string.format("[GATE-DBG] t=%.3f park player=%s bikeY=%.2f bikePath=%s",
				os.clock(), player.Name, _rd._bikeModel:GetPivot().Position.Y, _rd._bikeModel:GetFullName()))
			task.wait(0.5)
		end
		if _rd then DestroyRaceBike(_rd) end

		if player.Character then
			pcall(function() CollectionService:RemoveTag(player.Character, "ProjectMX_Racer") end)
			for _, part in ipairs(player.Character:GetDescendants()) do
				if part:IsA("BasePart") then
					pcall(function() part.CollisionGroup = "MX_FreeRoam" end)
				end
			end
		end

		print("[MX-DEBUG] Teleported", player.Name, "to exit spawn for race", race.RaceId)
	end)

	_telSet[_uid] = nil
	if _ok then
		_doneSet[_uid] = true
	else
		warn(string.format("[RaceServer] TeleportToExitSpawn errored for %s: %s — flag cleared, future calls allowed",
			player.Name, tostring(_err)))
	end
end

AddRacer = function(race, player)
	if race._destroyed then return false, "Race no longer exists" end
	if race.Phase ~= PHASE_INTERMISSION and race.Phase ~= PHASE_GATE_PICK then
		return false, "Race is not accepting new entrants right now"
	end
	if PlayerRaceMap[player.UserId] then return false, "You are already in a race" end
	if race._racerCount >= race.MaxRacers then return false, "Race is full" end

	local function GetSeatedBike(p)
		if not p.Character then return nil end
		local _hum = p.Character:FindFirstChildOfClass("Humanoid")
		local seat = _hum and _hum.SeatPart
		if not seat then return nil end
		return seat:FindFirstAncestorOfClass("Model")
	end

	local bikeModel = GetSeatedBike(player)
	if bikeModel then
		if bikeModel:GetAttribute("Blocked") == true then
			return false, "Your current bike is not allowed in races"
		end
		if race.HostType == "server" and bikeModel:GetAttribute("BikeClass") == "500" then
			return false, "500cc bikes are not allowed in server races"
		end
		if race.BikeClass and race.BikeClass ~= "open" then
			local bikeClass = bikeModel:GetAttribute("BikeClass") or "Open"
			local config = GetRaceConfig and GetRaceConfig() or RaceConfig
			local classDef = nil
			for _, c in ipairs(config.BIKE_CLASSES) do
				if c.Id == race.BikeClass then classDef = c; break end
			end
			if classDef then
				local allowed = false
				for _, cls in ipairs(classDef.Allowed) do
					if cls == bikeClass then allowed = true; break end
				end
				if not allowed then
					return false, "Your bike class (" .. bikeClass .. ") is not allowed in this " .. classDef.DisplayName .. " race"
				end
			end
		end
	end

	local racerData = RaceConfig.NewRacerData(player.UserId)

	if RaceDataStoreModule then
		pcall(function()
			local stats = RaceDataStoreModule.GetPlayerStats(player)
			if stats and stats.BestLapTimes and stats.BestLapTimes[race.TrackId] then
				racerData._savedBestLap = stats.BestLapTimes[race.TrackId]
			end
		end)
	end

	-- Freeroam bikes are destroyed on join: keeping the player seated on one
	-- broke race-bike seating. Jump first so the rider isn't inside the model
	-- when it goes.
	local primedBike, primedSeat = GetSeatedBikeForPlayer(player)
	if primedBike and not primedBike:GetAttribute("MX_RaceBike") then
		local _h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if _h then
			_h.Sit = false
			_h.Jump = true
			-- Wait for the SeatWeld to actually break. Callers teleport on the
			-- next line, and an un-awaited dismount left SeatPart populated so
			-- the teleport took its "with bike" branch and never moved the
			-- player -- the "sometimes host won't teleport" report.
			local _dd = os.clock() + 0.5
			while _h.SeatPart and os.clock() < _dd do task.wait() end
		end
		local _fr = primedBike
		-- Destroying the freeroam bike orphans its chassis gui (the chassis
		-- cleanup dies with the model), so clear the rider's guis here.
		ClearBikeGuis(player)
		task.delay(0.15, function()
			if _fr.Parent then _fr:Destroy() end
		end)
		primedBike, primedSeat = nil, nil
	end
	if primedBike then
		racerData._bikeModel = primedBike
		racerData._bikeSeat  = primedSeat
		print(string.format("[MX-DEBUG] Primed bike cache for %s: %s", player.Name, primedBike.Name))
	end

	race.Racers[player.UserId] = racerData
	race._racerCount += 1
	race._lastActivity = os.clock()
	PlayerRaceMap[player.UserId] = race.RaceId
	-- Rejoining the same race must re-arm the exit-teleport dedup.
	if race._exitTeleported then race._exitTeleported[player.UserId] = nil end
	if race._exitTeleporting then race._exitTeleporting[player.UserId] = nil end
	AnnounceRaceIfPublic(race)
	if player.UserId ~= race.HostPlayerId then
		TeleportToPart(player, race._stagingArea)
	end

	print(string.format("[RaceServer] %s joined %s | Racers: %d/%d | SavedPB: %s",
		player.Name, race.RaceId, race._racerCount, race.MaxRacers,
		racerData._savedBestLap and RaceUtil.FormatTime(racerData._savedBestLap) or "—"))
	NotifyAll(race)
	if race.HostPlayerId then
		local host = GetPlayerById(race.HostPlayerId)
		if host then
			RaceStateUpdate:FireClient(host, {
				RaceId = race.RaceId, Event = "RACER_COUNT_UPDATE",
				RacerCount = race._racerCount, MaxRacers = race.MaxRacers,
			})
		end
	end

	if race.Phase == PHASE_GATE_PICK then
		task.defer(function()
			RaceStateUpdate:FireClient(player, {
				RaceId = race.RaceId, Event = "GATE_SELECT_START",
				GateCount = #race._trackData.GateSlotNames,
				GateSlots = PackGateSlots(race),
				Duration = RaceConfig.TIMING.GATE_PICK_DURATION,
				HostPlayerId = race.HostPlayerId,
				HostType = race.HostType,
			})
		end)
	end

	local function HandleDeath()
		if not race.Racers[player.UserId] then return end
		-- Mid-race deaths are handled by the respawn rollback system in
		-- HandlePlayerAdded (rollback to last CP, MAX_RESPAWNS_PER_RACE limit).
		if race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD then return end
		-- Lobby deaths are harmless; keep the racer entered.
		if race.Phase == PHASE_INTERMISSION then return end
		-- Pre-race deaths (gate pick / countdown) must NOT eject the racer.
		-- Ejecting the host was fatal: it nils their client RaceId, so the
		-- BEGIN COUNTDOWN button's own guard makes it inert and the race sits
		-- until the idle timeout kills it. Respawn them onto their gate instead.
		if race.Phase == PHASE_GATE_PICK or race.Phase == PHASE_COUNTDOWN then
			local _preRd = race.Racers[player.UserId]
			local _reConn
			_reConn = player.CharacterAdded:Connect(function()
				if _reConn then _reConn:Disconnect() end
				task.wait(0.4)
				if race._destroyed or not race.Racers[player.UserId] then return end
				if race.Phase ~= PHASE_GATE_PICK and race.Phase ~= PHASE_COUNTDOWN then return end
				local _gp = _preRd and _preRd.GateSlot
					and race._gateSlotParts and race._gateSlotParts[_preRd.GateSlot]
				if not _gp then return end
				local _ok = SpawnAerialBike and SpawnAerialBike(race, player, _gp)
				if not _ok then
					TeleportToCFrame(player, GetPlayerSpawnCFrame(_gp))
				end
				if LockRacerOnGate and _preRd then LockRacerOnGate(_preRd, player) end
				print(string.format("[MX-DEBUG] %s died pre-race — restored to gate %s",
					player.Name, tostring(_preRd and _preRd.GateSlot)))
			end)
			return
		end
		local _rd = race.Racers[player.UserId]
		if _rd._dnfFired then return end
		_rd._dnfFired = true
		print(string.format("[MX-DEBUG] %s died/respawned during race — DNF", player.Name))
		TriggerDNF(race, player, "Died")
		RemoveRacer(race, player, "Died during race")
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = "DIED_DURING_RACE",
		})
		local _conn
		_conn = player.CharacterAdded:Connect(function(_char)
			if _conn then _conn:Disconnect() end
			task.wait(0.5)
			if race._stagingArea then TeleportToExitSpawn(player, race) end
		end)
	end
	local function ConnectDied(char)
		if not char then return end
		local h = char:FindFirstChildOfClass("Humanoid")
		if h then h.Died:Connect(HandleDeath) end
	end
	ConnectDied(player.Character)
	local _rdRef = race.Racers[player.UserId]
	local _caConn = player.CharacterAdded:Connect(function(char)
		if not race.Racers[player.UserId] then return end
		task.wait()
		ConnectDied(char)
	end)
	if _rdRef then _rdRef._charAddedConn = _caConn end

	return true, "Joined"
end

RemoveRacer = function(race, player, reason)
	if not race.Racers[player.UserId] then return end

	local racerData = race.Racers[player.UserId]
	if racerData._charAddedConn then racerData._charAddedConn:Disconnect(); racerData._charAddedConn = nil end
	if racerData.GateSlot then race.GateSlots[racerData.GateSlot] = nil end

	DestroyRaceBike(racerData)

	-- Unconditional group/tag restore: the exit-spawn teleport (which also does
	-- this) early-returns when a track has no _exitSpawn configured.
	if player.Character then
		pcall(function() CollectionService:RemoveTag(player.Character, "ProjectMX_Racer") end)
		for _, part in ipairs(player.Character:GetDescendants()) do
			if part:IsA("BasePart") then
				pcall(function() part.CollisionGroup = "MX_FreeRoam" end)
			end
		end
	end

	RemoveGateHighlight(race, player.UserId)
	if not racerData.Finished then
		race.LeftRacerData = race.LeftRacerData or {}
		local _elapsed = (race.RaceStartTick and race.RaceStartTick > 0) and (tick() - race.RaceStartTick) or 0
		race.LeftRacerData[player.UserId] = {
			Name           = player.Name,
			Lap            = racerData.CurrentLap,
			Checkpoint     = racerData.CurrentCheckpoint,
			BestLapTime    = racerData.BestLapTime,
			LapTimes       = racerData.LapTimes,
			SelectedBikeName = racerData.SelectedBikeName,
			CutCount       = racerData.CutCount,
			MissedCheckpoints = racerData.MissedCheckpoints,
			FalseStart     = racerData.FalseStart,
			TotalRaceTime  = _elapsed,
			DNFReason      = racerData.DNFReason or "Left race",
		}
	end
	race.Racers[player.UserId] = nil
	race._racerCount -= 1
	PlayerRaceMap[player.UserId] = nil
	-- DNF auto-spectate may have registered them as a spectator of this race;
	-- leaving must clear that too or they can never spectate anything else.
	if PlayerSpectateMap[player.UserId] == race.RaceId then
		PlayerSpectateMap[player.UserId] = nil
		if race.Spectators then race.Spectators[player.UserId] = nil end
		pcall(function() player.ReplicationFocus = nil end)
	end

	if race.Spectators then
		for _specUserId in pairs(race.Spectators) do
			local _specPlayer = GetPlayerById(_specUserId)
			if _specPlayer then
				SpectateUpdate:FireClient(_specPlayer, { RaceId = race.RaceId, Event = "TARGET_LEFT", UserId = player.UserId })
			end
		end
	end

	print(string.format("[RaceServer] %s left %s | Reason: %s",
		player.Name, race.RaceId, reason or "unknown"))
	NotifyAll(race)
	if race.HostPlayerId then
		local host = GetPlayerById(race.HostPlayerId)
		if host then
			RaceStateUpdate:FireClient(host, {
				RaceId = race.RaceId, Event = "RACER_COUNT_UPDATE",
				RacerCount = race._racerCount, MaxRacers = race.MaxRacers,
			})
		end
	end

	if race._racerCount == 0 and not race._destroyed and race.Phase ~= PHASE_FINISHED then
		print("[MX-DEBUG] No racers remaining — cancelling race")
		CancelRace(race, "No racers remaining")
	elseif (race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD)
		and not race._destroyed and AllRacersFinishedOrDNF(race) then
		-- Last active racer left mid-race: don't make the finishers sit
		-- through the remaining grace timer.
		EndRace(race)
	end
end

AddSpectator = function(race, player)
	if race._destroyed or PlayerSpectateMap[player.UserId] then return false end
	race.Spectators[player.UserId] = true
	PlayerSpectateMap[player.UserId] = race.RaceId
	BroadcastState(race)
	return true
end

RemoveSpectator = function(race, player)
	print("[MX-DEBUG] RemoveSpectator:", player.Name, "from", race.RaceId)
	if player then player.ReplicationFocus = nil end
	race.Spectators[player.UserId] = nil
	PlayerSpectateMap[player.UserId] = nil
	BroadcastState(race)
end

local function SetAllRacerHumanoidProperties(race, walkSpeed, jumpPower, jumpHeight, eventName)
	for userId in pairs(race.Racers) do
		local p = GetPlayerById(userId)
		if p and p.Character then
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.WalkSpeed, h.JumpPower, h.JumpHeight = walkSpeed, jumpPower, jumpHeight
			end
		end
	end
	BroadcastToRacers(race, RaceStateUpdate, { RaceId = race.RaceId, Event = eventName })
end

LockRacersOnGates = function(race) SetAllRacerHumanoidProperties(race, 0, 0, 0, "CONTROLS_LOCKED") end
UnlockRacers     = function(race) SetAllRacerHumanoidProperties(race, 16, 50, 7.2, "CONTROLS_UNLOCKED") end

local function RestorePlayerControl(player)
	if not (player and player.Character) then return end
	local h = player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed, h.JumpPower, h.JumpHeight = 16, 50, 7.2
		h.Sit = false
		h.PlatformStand = false
	end
	for _, _d in ipairs(player.Character:GetDescendants()) do
		if _d:IsA("BodyMover") or _d:IsA("AlignPosition") or _d:IsA("AlignOrientation") then
			_d:Destroy()
		end
	end
end

local function WeldOneBikeToGate(race, rd, userId)
	if not (rd._bikeModel and rd._bikeModel.Parent) then return false end
	local primary = rd._bikeModel.PrimaryPart
	if not (primary and primary.Parent) then return false end
	if rd._countdownAnchored then return false end
	if rd._weldInFlight then return false end
	if race._greenReleased then return false end
	local gateSlot = rd.GateSlot and race._gateSlotParts and race._gateSlotParts[rd.GateSlot]
	if not (gateSlot and gateSlot.Parent) then return false end

	rd._weldInFlight = true
	local _weldBikeRef = rd._bikeModel

	pcall(function() primary:SetNetworkOwner(nil) end)

	local _balPart = rd._bikeModel:FindFirstChild("bal", true)
	local _leanGyro = _balPart and _balPart:FindFirstChild("LeanGyro")
	local _trip = rd._bikeModel:FindFirstChild("TripleTreeHinge", true)
	local _steerGyro = _trip and _trip:FindFirstChild("SteeringGyro")
	local _rSection = rd._bikeModel:FindFirstChild("RearSection")
	local _rAxlePart = _rSection and _rSection:FindFirstChild("Axle")
	local _rStab = _rAxlePart and _rAxlePart:FindFirstChild("Stabilizer")
	local _fSection = rd._bikeModel:FindFirstChild("FrontSection")
	local _fAxlePart = _fSection and _fSection:FindFirstChild("Axle")
	local _fStab = _fAxlePart and _fAxlePart:FindFirstChild("Stabilizer")
	local _rHinge = _rAxlePart and _rAxlePart:FindFirstChild("HingeConstraint")

	local _armDeadline = os.clock() + 2
	while _leanGyro and _leanGyro.MaxTorque.Magnitude == 0 and os.clock() < _armDeadline do
		task.wait()
	end
	if _leanGyro and _leanGyro.MaxTorque.Magnitude == 0 then
		_leanGyro.MaxTorque = Vector3.new(0, 0, 600)
		print(string.format("[MX-DEBUG] gyro-arm-fallback userId=%d", userId))
	end
	-- The gyro-arm loop above can yield up to 2s: if the green release fired
	-- during the wait, welding now would bolt the bike to the gate with
	-- nothing left to unweld it.
	if race._greenReleased or race._destroyed then
		rd._weldInFlight = nil
		return false
	end
	if rd._countdownAnchored
		or rd._bikeModel ~= _weldBikeRef
		or not (rd._bikeModel and rd._bikeModel.Parent)
		or not primary.Parent
		or not gateSlot.Parent then
		rd._weldInFlight = nil
		return false
	end

	print(string.format("[MX-DEBUG] gyro-state userId=%d phase=pre-freeze leanMaxTorque=%s steerMaxTorque=%s motorMaxTorque=%s",
		userId,
		_leanGyro and tostring(_leanGyro.MaxTorque) or "nil",
		_steerGyro and tostring(_steerGyro.MaxTorque) or "nil",
		_rHinge and tostring(_rHinge.MotorMaxTorque) or "nil"))

	rd._gyroRestore = {}
	for _, _g in ipairs({_leanGyro, _steerGyro, _rStab, _fStab}) do
		if _g and _g:IsA("BodyGyro") then
			rd._gyroRestore[#rd._gyroRestore + 1] = { _g, _g.MaxTorque }
		end
	end

	FreezeBikePhysics(rd._bikeModel)

	print(string.format("[MX-DEBUG] gyro-state userId=%d phase=post-freeze leanMaxTorque=%s steerMaxTorque=%s motorMaxTorque=%s",
		userId,
		_leanGyro and tostring(_leanGyro.MaxTorque) or "nil",
		_steerGyro and tostring(_steerGyro.MaxTorque) or "nil",
		_rHinge and tostring(_rHinge.MotorMaxTorque) or "nil"))

	for _, _entry in ipairs(rd._gyroRestore) do
		local _g, _mt = _entry[1], _entry[2]
		if _g and _g.Parent then _g.MaxTorque = _mt end
	end
	rd._gyroRestore = nil

	local _front = rd._bikeModel:FindFirstChild("FrontSection")
	local _rear  = rd._bikeModel:FindFirstChild("RearSection")
	local _fWheel = _front and _front:FindFirstChild("Wheel")
	local _rWheel = _rear and _rear:FindFirstChild("Wheel")
	local _rayParams = RaycastParams.new()
	_rayParams.FilterDescendantsInstances = { rd._bikeModel }
	_rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local function _gapBelow(part)
		if not part then return -1 end
		local origin = part.Position
		local radius = part.Size.Y * 0.5
		local result = workspace:Raycast(origin, Vector3.new(0, -20, 0), _rayParams)
		if not result then return -1 end
		return (origin.Y - radius) - result.Position.Y
	end
	local _fGap = _gapBelow(_fWheel)
	local _rGap = _gapBelow(_rWheel)
	print(string.format("[MX-DEBUG] weld-target userId=%d primaryName=%s primaryY=%.2f gateSlotY=%.2f frontGap=%.2f rearGap=%.2f",
		userId, primary.Name, primary.Position.Y, gateSlot.Position.Y, _fGap, _rGap))
	local _assemblyMass = 0
	pcall(function() _assemblyMass = primary.AssemblyMass end)
	print(string.format("[MX-DEBUG] mass userId=%d primaryMass=%.1f assemblyMass=%.1f", userId, primary:GetMass(), _assemblyMass))

	local _up = primary.CFrame.UpVector
	print(string.format("[MX-DEBUG] weld-pose userId=%d upDot=%.3f", userId, _up:Dot(Vector3.yAxis)))

	local wc = Instance.new("WeldConstraint")
	wc.Part0 = primary
	wc.Part1 = gateSlot
	wc.Parent = primary
	rd._countdownGateWeld = wc
	rd._countdownWelds = rd._countdownWelds or {}
	rd._countdownWelds[#rd._countdownWelds + 1] = wc

	if rd._aerialAlign and rd._aerialAlign.Parent then
		rd._aerialAlign.Enabled = false
	end
	rd._countdownAnchored = true
	rd._weldInFlight = nil

	race._countdownBikeAnchors = race._countdownBikeAnchors or {}
	race._countdownBikeAnchors[#race._countdownBikeAnchors + 1] = true

	return true
end

local function IsBikeAllowedInRace(race, bikeName)
	local _veh = ServerStorage:FindFirstChild("Vehicles")
	local _t = _veh and bikeName and _veh:FindFirstChild(bikeName)
	if not _t then return false, "Bike not found" end
	if _t:GetAttribute("Blocked") == true then return false, "Bike is banned" end
	local _bc = _t:GetAttribute("BikeClass") or "Open"
	if race.HostType == "server" and _bc == "500" then
		return false, "500cc bikes are not allowed in server races"
	end
	if race.BikeClass and race.BikeClass ~= "open" then
		local _def
		for _, c in ipairs(RaceConfig.BIKE_CLASSES) do if c.Id == race.BikeClass then _def = c; break end end
		if _def and _def.Allowed then
			local _ok = false
			for _, cls in ipairs(_def.Allowed) do if cls == _bc then _ok = true; break end end
			if not _ok then return false, "Bike class not allowed in this race" end
		end
	end
	return true
end

SpawnAerialBike = function(race, player, gatePart)
	local rd = race.Racers[player.UserId]
	if not rd then return false, "Not in race" end
	-- Dismount BEFORE destroying the old bike: destroying a model out from
	-- under a seated rider strands the chassis cleanup (orphaned gauge) and
	-- corrupts the next mount. Reachable simply by re-picking a gate.
	if rd._bikeModel and rd._bikeModel.Parent then
		local _dHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if _dHum and _dHum.SeatPart and _dHum.SeatPart:IsDescendantOf(rd._bikeModel) then
			_dHum.Sit = false
			local _dd = os.clock() + 0.4
			while _dHum.SeatPart and os.clock() < _dd do task.wait() end
		end
	end
	local _wcCount = rd._countdownWelds and #rd._countdownWelds or 0
	print(string.format("[MX-DEBUG] SpawnAerialBike: race=%s player=%s bike=%s gate=%s existingWelds=%d", race.RaceId, player.Name, tostring(rd.SelectedBikeName), gatePart and gatePart.Name or "nil", _wcCount))
	_GATEDBG("spawn-aerial", race, rd.GateSlot)
	if rd._bikeModel and rd._bikeModel.Parent then DestroyRaceBike(rd) end

	local bikeName = rd.SelectedBikeName
	if not bikeName then return false, "Pick a bike first" end

	local _allowed, _why = IsBikeAllowedInRace(race, bikeName)
	if not _allowed then return false, _why end

	-- Pull the gate area into the player's streamed region BEFORE spawning:
	-- far-away joins otherwise seat the rider onto physics that isn't
	-- streamed in yet, which is what breaks bikes.
	pcall(function()
		player:RequestStreamAroundAsync(gatePart.Position, 2)
	end)

	local vehicles = ServerStorage:FindFirstChild("Vehicles")
	local template = vehicles and vehicles:FindFirstChild(bikeName)
	if not template then return false, "Bike not found: " .. tostring(bikeName) end

	local bike = template:Clone()
	bike:SetAttribute("MX_RaceBike", true)
	local primary = bike.PrimaryPart
	if not primary then
		bike:Destroy()
		return false, "Bike has no PrimaryPart"
	end
	local vSeat = bike:FindFirstChildOfClass("VehicleSeat") or bike:FindFirstChild("DriveSeat", true)
	if not vSeat or not vSeat:IsA("VehicleSeat") then
		bike:Destroy()
		return false, "Bike has no VehicleSeat"
	end
	local seatOffsetRotation = primary.CFrame:ToObjectSpace(vSeat.CFrame).Rotation
	local targetRotation = gatePart.CFrame.Rotation * seatOffsetRotation:Inverse()

	local raceBikesFolder = workspace:FindFirstChild("RaceBikes")
	if not raceBikesFolder then
		raceBikesFolder = Instance.new("Folder")
		raceBikesFolder.Name = "RaceBikes"
		raceBikesFolder.Parent = workspace
	end
	bike.Parent = raceBikesFolder

	local aerialPos = gatePart.CFrame * CFrame.new(0, ZONE_HIGHLIGHT_OFFSET_Y + 8, ZONE_HIGHLIGHT_OFFSET_Z)
	local aerialCF = CFrame.new(aerialPos.Position) * targetRotation
	bike:PivotTo(aerialCF)

	local attach = Instance.new("Attachment")
	attach.Name = "AerialDropAttachment"
	attach.Parent = primary

	local align = Instance.new("AlignOrientation")
	align.Name = "AerialDropAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attach
	align.CFrame = targetRotation
	align.MaxTorque = math.huge
	align.MaxAngularVelocity = math.huge
	align.Responsiveness = 200
	align.Parent = primary

	pcall(function() primary:SetNetworkOwner(nil) end)
	primary.AssemblyLinearVelocity  = Vector3.zero
	primary.AssemblyAngularVelocity = Vector3.zero

	-- Never seat a rider on a chassis that hasn't finished initializing —
	-- that is what "breaks" bikes, especially after long-distance teleports.
	-- Initialize destroys Tuner.Plugins when done; wait up to 25s total
	-- instead of the old 5s give-up-and-seat-anyway.
	local tuner = bike:FindFirstChild("Tuner")
	local deadline = os.clock() + 10
	while tuner and tuner:FindFirstChild("Plugins") and os.clock() < deadline do
		task.wait()
	end
	if tuner and tuner:FindFirstChild("Plugins") then
		warn(string.format("[F2] AC6 init slow for %s on %s — extending wait", player.Name, bike.Name))
		local hardDeadline = os.clock() + 15
		while tuner:FindFirstChild("Plugins") and os.clock() < hardDeadline do
			task.wait(0.25)
		end
	end
	task.wait()

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		bike:Destroy()
		return false, "Player has no Humanoid"
	end

	pcall(function() primary:SetNetworkOwner(player) end)

	-- Player may still be seated on a freeroam bike (public spawner): Sit() on
	-- an already-seated humanoid silently fails — that was the "bike failed to
	-- spawn" report. Dismount first.
	if humanoid.SeatPart then
		humanoid.Sit = false
		task.wait(0.25)
	end
	task.wait(0.1)

	SeatPlayerClean(player, vSeat, humanoid)
	task.wait()
	if vSeat.Occupant ~= humanoid then
		warn(string.format("[F2] Sit() didn't take for %s, retrying", player.Name))
		pcall(function() primary:SetNetworkOwner(player) end)
		task.wait(0.1)
		SeatPlayerClean(player, vSeat, humanoid)
		task.wait()
		if vSeat.Occupant ~= humanoid then
			warn(string.format("[F2] Force-seat FAILED twice for %s on %s", player.Name, bike.Name))
			bike:Destroy()
			return false, "Could not seat player on bike"
		end
	end

	-- The AC6 chassis hands out controls only via a DriveSeat.ChildAdded
	-- (SeatWeld) listener connected at the END of Tuner.Initialize. Under load
	-- the 5s init deadline above can pass first, so the seat event is missed
	-- and the bike is dead (no Drive GUI, engine off). Re-seat until the
	-- Interface GUI shows up.
	task.spawn(function()
		for _ = 1, 4 do
			task.wait(2)
			if race._destroyed then return end
			if rd._bikeModel ~= nil and rd._bikeModel ~= bike then return end
			if race.Phase ~= PHASE_INTERMISSION and race.Phase ~= PHASE_GATE_PICK then return end
			if not (bike.Parent and vSeat.Parent and humanoid.Parent) then return end
			if vSeat.Occupant ~= humanoid then return end
			local pg = player:FindFirstChild("PlayerGui")
			if pg and pg:FindFirstChild("Interface") then return end
			local tunerNow = bike:FindFirstChild("Tuner")
			if tunerNow and tunerNow:FindFirstChild("Plugins") then continue end
			if rd._countdownAnchored or rd._countdownGateWeld or rd._weldInFlight then continue end
			warn(string.format("[F2] Interface missing for %s — re-seating to re-arm chassis", player.Name))
			humanoid.Sit = false
			task.wait(0.4)
			if bike.Parent and vSeat.Parent and humanoid.Parent then
				pcall(function() primary:SetNetworkOwner(player) end)
				SeatPlayerClean(player, vSeat, humanoid)
			end
		end
	end)

	local _sittingPart = humanoid.SeatPart
	local _sittingBikeName = "nil"
	if _sittingPart then
		local _m = _sittingPart:FindFirstAncestorOfClass("Model")
		if _m then _sittingBikeName = _m.Name end
	end
	print(string.format("[MX-DEBUG] sit-result userId=%d seatedBike=%s humanoidSeat=%s",
		player.UserId,
		_sittingBikeName,
		_sittingPart and _sittingPart.Name or "nil"))

	rd._bikeSeat = vSeat
	rd._aerialAlign = align
	rd._aerialAttachment = attach
	rd._bikeModel = bike
	return true
end

DestroyRaceBike = function(rd)
	if not rd then return end
	if rd._countdownWelds then
		for _, _w in ipairs(rd._countdownWelds) do
			if _w and _w.Parent then _w:Destroy() end
		end
	end
	if rd._countdownGateWeld and rd._countdownGateWeld.Parent then rd._countdownGateWeld:Destroy() end
	if rd._countdownAnchorMap and rd._bikeModel and rd._bikeModel.Parent then
		SetBikeAnchored(rd._bikeModel, false, rd._countdownAnchorMap)
	end
	if rd._aerialAlign and rd._aerialAlign.Parent then rd._aerialAlign:Destroy() end
	if rd._aerialAttachment and rd._aerialAttachment.Parent then rd._aerialAttachment:Destroy() end
	-- Only destroy race-spawned clones; AddRacer primes the player's personal
	-- free-roam bike into rd._bikeModel and that one must survive leaving.
	if rd._bikeModel and rd._bikeModel.Parent and rd._bikeModel:GetAttribute("MX_RaceBike") then
		rd._bikeModel:Destroy()
	end
	rd._aerialAlign = nil
	rd._aerialAttachment = nil
	rd._bikeModel = nil
	rd._bikeSeat = nil
	rd._countdownAnchored = nil
	rd._countdownGateWeld = nil
	rd._countdownWelds = nil
	rd._countdownAnchorMap = nil
	rd._weldInFlight = nil
	rd._landWeldPending = nil
end

LockRacerOnGate = function(rd, player)
	if player and player.Character then
		local h = player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.WalkSpeed = 0
			h.JumpPower = 0
			h.JumpHeight = 0
		end
	end
	rd._gateLocked = true
end

SelectGateSlot = function(race, player, slotNumber)
	if race.Phase ~= PHASE_GATE_PICK then
		if not (race._gatePickGraceUntil and tick() < race._gatePickGraceUntil) then
			return false, "Gate selection is not open right now"
		end
	end

	local racerData = race.Racers[player.UserId]
	if not racerData then return false, "You are not in this race" end

	local maxSlots = #race._trackData.GateSlotNames
	if slotNumber < 1 or slotNumber > maxSlots then return false, "Invalid gate slot number" end

	if race.GateSlots[slotNumber] and race.GateSlots[slotNumber] ~= player.UserId then
		return false, "Gate " .. slotNumber .. " is already taken"
	end

	if race.GateSlots[slotNumber] == player.UserId then
		return false, "You already selected this gate"
	end

	if racerData.GateSlot then
		race.GateSlots[racerData.GateSlot] = nil
		RemoveGateHighlight(race, player.UserId)
	end

	race.GateSlots[slotNumber] = player.UserId
	racerData.GateSlot = slotNumber

	local gatePart = race._gateSlotParts[slotNumber]
	local aerialSucceeded = false
	if gatePart then
		local ok, err = SpawnAerialBike(race, player, gatePart)
		if ok then
			aerialSucceeded = true
		else
			-- A bikeless racer locked at the gate is a guaranteed validation DNF
			-- with no way out; remove them cleanly instead.
			warn(string.format("[F4] Aerial spawn failed for %s: %s — removing from race", player.Name, tostring(err)))
			RaceStateUpdate:FireClient(player, {
				RaceId = race.RaceId, Event = "KICKED_FROM_RACE",
				Reason = "Bike spawn failed — please rejoin",
			})
			RemoveRacer(race, player, "Bike spawn failed")
			TeleportToExitSpawn(player, race)
			BroadcastToAll(race, RaceStateUpdate, {
				RaceId = race.RaceId, Event = "GATE_UPDATE", GateSlots = PackGateSlots(race),
			})
			return false, "Bike spawn failed"
		end
	end

	LockRacerOnGate(race.Racers[player.UserId], player)

	CreateGateHighlight(race, player.UserId, slotNumber)

	BroadcastToAll(race, RaceStateUpdate, {
		RaceId = race.RaceId, Event = "GATE_UPDATE", GateSlots = PackGateSlots(race),
	})

	RaceStateUpdate:FireClient(player, {
		RaceId = race.RaceId, Event = "GATE_SELECTED", Slot = slotNumber,
	})

	print("[MX-DEBUG]", player.Name, "selected gate", slotNumber, "in race", race.RaceId)
	if aerialSucceeded then
		return true, "Gate " .. slotNumber .. " selected"
	else
		return true, "Gate " .. slotNumber .. " — bike unavailable, try rejoining"
	end
end

local function ShuffleArray(arr)
	for i = #arr, 2, -1 do
		local j = math.random(1, i)
		arr[i], arr[j] = arr[j], arr[i]
	end
end

local function IsClass500(bikeName)
	local _veh = ServerStorage:FindFirstChild("Vehicles")
	local _t = _veh and bikeName and _veh:FindFirstChild(bikeName)
	return _t ~= nil and _t:GetAttribute("BikeClass") == "500"
end

local function ChooseDefaultBikeForRace(race)
	local vehicles = ServerStorage:FindFirstChild("Vehicles")
	if not vehicles then return nil end

	local classDef = nil
	if race.BikeClass and race.BikeClass ~= "open" then
		for _, c in ipairs(RaceConfig.BIKE_CLASSES) do
			if c.Id == race.BikeClass then classDef = c; break end
		end
	end

	for _, template in ipairs(vehicles:GetChildren()) do
		if template:GetAttribute("Blocked") ~= true then
			if race.HostType == "server" and template:GetAttribute("BikeClass") == "500" then continue end
			if not classDef or not classDef.Allowed then
				return template.Name
			end
			local bikeClass = template:GetAttribute("BikeClass") or "Open"
			for _, cls in ipairs(classDef.Allowed) do
				if cls == bikeClass then return template.Name end
			end
		end
	end
	return nil
end

AutoAssignGates = function(race)
	local unassigned = {}
	for userId, data in pairs(race.Racers) do
		if not data.GateSlot then unassigned[#unassigned + 1] = userId end
	end
	if #unassigned == 0 then return end

	local available = {}
	for i = 1, #race._trackData.GateSlotNames do
		if not race.GateSlots[i] then available[#available + 1] = i end
	end

	ShuffleArray(available)
	print("[MX-DEBUG] Auto-assigning", #unassigned, "racers to", #available, "available gates")

	for index, userId in ipairs(unassigned) do
		if index > #available then break end
		local slot = available[index]
		race.GateSlots[slot] = userId
		race.Racers[userId].GateSlot = slot

		local p = GetPlayerById(userId)
		if p then
			local gp = race._gateSlotParts[slot]
			if gp then
				local rd = race.Racers[userId]
				if not rd.SelectedBikeName then
					rd.SelectedBikeName = ChooseDefaultBikeForRace(race)
					if rd.SelectedBikeName then
						print(string.format("[MX-DEBUG] Auto-assigned default bike %s to %s", rd.SelectedBikeName, p.Name))
					end
				end
				local ok, err = SpawnAerialBike(race, p, gp)
				if not ok then
					TeleportToCFrame(p, GetPlayerSpawnCFrame(gp))
					warn(string.format("[F4] Auto-assign bike unavailable for %s (%s) — using fallback TP", p.Name, tostring(err)))
				end
			end
			LockRacerOnGate(race.Racers[userId], p)
			CreateGateHighlight(race, userId, slot)

			RaceStateUpdate:FireClient(p, {
				RaceId = race.RaceId, Event = "GATE_SELECTED", Slot = slot,
			})
		end
	end
end

HandleOverflow = function(race)
	local maxAllowed = math.min(race.MaxRacers, #race._trackData.GateSlotNames)
	if race._racerCount <= maxAllowed then return end

	local overflow = race._racerCount - maxAllowed
	local userIds = RaceUtil.DictKeys(race.Racers)
	ShuffleArray(userIds)

	print("[MX-DEBUG] Overflow:", race._racerCount, "racers vs", maxAllowed, "max — removing", overflow)

	local removed = 0
	for _, userId in ipairs(userIds) do
		if removed >= overflow then break end
		if userId == race.HostPlayerId then continue end

		local p = GetPlayerById(userId)
		if p then
			RemoveRacer(race, p, "Overflow — race is full")
			-- No AddSpectator: the client never enters spectate mode for overflow,
			-- so a server-side spectator entry only wrong-groups their character
			-- and blocks spectating other races.
			RaceStateUpdate:FireClient(p, {
				RaceId = race.RaceId, Event = "OVERFLOW_SPECTATE",
				Reason = "The race is full — you have been moved to spectator.",
			})
			removed += 1
		end
	end
end

local function StartGateZoneMonitor(race)
	local thisGen = (race._gateZoneMonitorGen or 0) + 1
	race._gateZoneMonitorGen = thisGen

	local interval       = RaceConfig.GATE.ZONE_MONITOR_INTERVAL or 0.5
	local graceSec       = RaceConfig.GATE.WRONG_GATE_GRACE_SEC or 5

	task.spawn(function()
		local warnUntil    = {}

		while not race._destroyed and race._gateZoneMonitorGen == thisGen
			and race.Phase == PHASE_GATE_PICK do

			for userId, rd in pairs(race.Racers) do
				if rd.GateSlot and not rd.DNF then
					if not rd._countdownAnchored and not rd._landWeldPending and not rd._weldInFlight
						and rd._bikeModel and rd._bikeModel.Parent then
						local primary = rd._bikeModel.PrimaryPart
						local gatePart = race._gateSlotParts[rd.GateSlot]
						if primary and gatePart then
							local gateY = gatePart.Position.Y
							local v = primary.AssemblyLinearVelocity
							if (primary.Position.Y - gateY <= 3) and (v.Y > -8) then
								local _expectedBike = rd._bikeModel
								rd._landWeldPending = true
								task.spawn(function()
									if rd._bikeModel == _expectedBike
										and rd._bikeModel and rd._bikeModel.Parent then
										WeldOneBikeToGate(race, rd, userId)
									end
									rd._landWeldPending = nil
								end)
							end
						end
					end
					local p = GetPlayerById(userId)
					local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if hrp then
						local hrpPos = hrp.Position
						local inOwnZone = IsPositionInSlotZone(race, hrpPos, rd.GateSlot)

						if not inOwnZone then
							local inWrongSlot = nil
							for slotIdx = 1, #race._gateSlotParts do
								if slotIdx ~= rd.GateSlot and IsPositionInSlotZone(race, hrpPos, slotIdx) then
									inWrongSlot = slotIdx
									break
								end
							end

							if inWrongSlot then
								if not warnUntil[userId] then
									warnUntil[userId] = tick() + graceSec
									RaceStateUpdate:FireClient(p, {
										RaceId = race.RaceId, Event = "WRONG_GATE_WARNING",
										YourGate = rd.GateSlot, CurrentlyIn = inWrongSlot,
										GraceSeconds = graceSec,
									})
									print(string.format("[MX-DEBUG] %s is in WRONG gate %d (assigned %d) — grace started",
										p.Name, inWrongSlot, rd.GateSlot))
								elseif tick() > warnUntil[userId] then
									local correctGate = race._gateSlotParts[rd.GateSlot]
									if correctGate then
										DetachCountdownGateWeld(rd)
										local _prim = rd._bikeModel and rd._bikeModel.PrimaryPart
										if _prim then _prim.Anchored = false end
										rd._countdownAnchored = nil
										TeleportToCFrame(p, GetPlayerSpawnCFrame(correctGate))
										local _expectBike = rd._bikeModel
										task.delay(0.4, function()
											if not race._destroyed
												and (race.Phase == PHASE_GATE_PICK or race.Phase == PHASE_COUNTDOWN)
												and rd._bikeModel == _expectBike and rd._bikeModel and rd._bikeModel.Parent then
												WeldOneBikeToGate(race, rd, userId)
											end
										end)
									end
									warnUntil[userId] = nil
									RaceStateUpdate:FireClient(p, {
										RaceId = race.RaceId, Event = "WRONG_GATE_TELEPORTED",
										YourGate = rd.GateSlot,
									})
									print(string.format("[MX-DEBUG] %s teleported to correct gate %d (grace expired)",
										p.Name, rd.GateSlot))
								end
							else
								warnUntil[userId] = nil
							end
						else
							warnUntil[userId] = nil
						end
					end
				end
			end

			task.wait(interval)
		end
	end)
end

ValidateRacersAtGates = function(race)
	print("[MX-DEBUG] Validating racers at gates for race", race.RaceId)
	local toDNF = {}
	for userId, racerData in pairs(race.Racers) do
		if racerData._aerialAlign then continue end
		if not racerData.DNF and not racerData.Finished and not IsPlayerInZone(race, userId, racerData) then
			toDNF[#toDNF + 1] = userId
		end
	end
	for _, userId in ipairs(toDNF) do
		local p = GetPlayerById(userId)
		if p then
			print("[MX-DEBUG] Pre-race DNF:", p.Name, "— not in green zone")
			TriggerDNF(race, p, "Did not reach gate in time")
		end
	end
	return #toDNF
end

local falseStartThreads = {}

local function StartFalseStartMonitor(race)
	if falseStartThreads[race.RaceId] then return end
	falseStartThreads[race.RaceId] = true
	print("[MX-DEBUG] False start monitor started for race", race.RaceId)

	task.spawn(function()
		local threshold = RaceConfig.GATE.FALSE_START_THRESHOLD
		while not race._destroyed and race.Phase == PHASE_COUNTDOWN
			and falseStartThreads[race.RaceId] do

			for userId, racerData in pairs(race.Racers) do
				if racerData.GateSlot and not racerData.FalseStart and not racerData.DNF then
					local p = GetPlayerById(userId)
					if p and p.Character then
						local hrp = p.Character:FindFirstChild("HumanoidRootPart")
						local gatePart = race._gateSlotParts[racerData.GateSlot]
						if hrp and gatePart then
							local localPos = gatePart.CFrame:PointToObjectSpace(hrp.Position)
							if localPos.Z < -threshold then
								racerData.FalseStart = true
								FalseStartNotify:FireClient(p, { RaceId = race.RaceId })
								PenaltyNotify:FireClient(p, {
									RaceId = race.RaceId, Type = RaceConfig.PENALTY.FALSE_START,
								})
								hrp.CFrame = GetPlayerSpawnCFrame(gatePart)
								print(string.format("[RaceServer] FALSE START: %s crossed gate %d (localZ=%.1f)",
									p.Name, racerData.GateSlot, localPos.Z))
							end
						end
					end
				end
			end
			task.wait(0.2)
		end
		falseStartThreads[race.RaceId] = nil
	end)
end

local function StopFalseStartMonitor(race) falseStartThreads[race.RaceId] = nil end

ConnectCheckpoints = function(race)
	local total = #race._checkpointParts
	race._checkpointDebounce = {}
	print("[MX-DEBUG] Connecting", total, "checkpoints for race", race.RaceId)

	local AC = RaceConfig.ANTI_CHEAT

	for cpIndex, cp in ipairs(race._checkpointParts) do
		if not cp then continue end

		local conn = cp.Touched:Connect(function(hit)
			if race._destroyed then return end
			local phase = race.Phase
			if phase ~= PHASE_RACING and phase ~= PHASE_GRACE_PERIOD then return end

			local p = Players:GetPlayerFromCharacter(hit.Parent)
			if not p then return end

			local rd = race.Racers[p.UserId]
			if not rd or rd.Finished or rd.DNF then return end

			-- Anti-fly + seat gate: admin fly earns nothing, and checkpoints only
			-- count while seated on YOUR race bike (kills fly-to-checkpoint,
			-- on-foot touches, and riding someone else's bike through gates).
			-- Safe with retry: the settle-hold happens at your LAST checkpoint,
			-- never at a new one.
			if IsFlyActive(p) then return end
			do
				local _gHum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				local _gSeat = _gHum and _gHum.SeatPart
				if not (_gSeat and _gSeat:IsA("VehicleSeat")) then return end
				if rd._bikeModel and rd._bikeModel.Parent and not _gSeat:IsDescendantOf(rd._bikeModel) then return end
			end

			-- Anti-cheat: reject checkpoint touches from players not seated on a vehicle seat.
			if AC.REQUIRE_VEHICLE_SEAT then
				local _humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if _humanoid then
					local _seat = _humanoid.SeatPart
					if not _seat or not (_seat:IsA("VehicleSeat") or _seat:IsA("Seat")) then
						return
					end
				else
					return
				end
			end

			local crossCpWindow = AC.GLOBAL_CP_DEBOUNCE_SEC or 0.05
			if rd._lastCpTouchTick and (tick() - rd._lastCpTouchTick) < crossCpWindow then
				return
			end

			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hrp and AC.MAX_Y_DEVIATION > 0 then
				local cpY = race._checkpointPositions[cpIndex] and race._checkpointPositions[cpIndex].Y
				if cpY and (hrp.Position.Y - cpY) > AC.MAX_Y_DEVIATION then
					if RaceAdminModule then
						RaceAdminModule.SendWebhookAntiCheat(p.Name, "FlyOver",
							string.format("CP%d Y-deviation %.1f > %d", cpIndex,
								hrp.Position.Y - cpY, AC.MAX_Y_DEVIATION))
					end
					warn(string.format("[RaceServer] ANTI-CHEAT: %s hit CP%d at Y+%.1f (max %d) — rejected",
						p.Name, cpIndex, hrp.Position.Y - cpY, AC.MAX_Y_DEVIATION))
					return
				end
			end

			if race.IsPaused then return end
			local debounceKey = p.UserId .. "_" .. cpIndex
			if race._checkpointDebounce[debounceKey] then return end
			race._checkpointDebounce[debounceKey] = true
			task.delay(AC.CP_TOUCHED_DEBOUNCE_SEC or 0.1, function()
				if race._checkpointDebounce then race._checkpointDebounce[debounceKey] = nil end
			end)

			if AC.REQUIRE_GROUNDED and hrp then
				local velY = hrp.AssemblyLinearVelocity.Y
				local airBypass = math.abs(velY) > (AC.AIR_BYPASS_VELOCITY_Y or 25)
				if not airBypass then
					local rayDist = AC.GROUND_RAYCAST_DISTANCE or 8
					local rayParams = RaycastParams.new()
					rayParams.FilterType = Enum.RaycastFilterType.Include
					rayParams.FilterDescendantsInstances = CollectionService:GetTagged(AC.TRACK_SURFACE_TAG or "TrackSurface")
					rayParams.IgnoreWater = true
					local rayResult = workspace:Raycast(hrp.Position, Vector3.new(0, -rayDist, 0), rayParams)
					if not rayResult then
						rd._offTrackFlagCount = (rd._offTrackFlagCount or 0) + 1
						local flagsBeforeDnf = AC.OFFTRACK_FLAGS_BEFORE_DNF or 0
						warn(string.format(
							"[RaceServer] ANTI-CHEAT: %s hit CP%d off-track (no TrackSurface within %d studs below HRP, velY=%.1f) — rejected (flag %d/%d)",
							p.Name, cpIndex, rayDist, velY, rd._offTrackFlagCount, flagsBeforeDnf))
						if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
							RaceAdminModule.SendWebhookAntiCheat(p.Name, "OffTrack",
								string.format("CP%d, no TrackSurface within %d studs, velY=%.1f (flag %d/%d)",
									cpIndex, rayDist, velY, rd._offTrackFlagCount, flagsBeforeDnf))
						end
						if flagsBeforeDnf > 0 and rd._offTrackFlagCount >= flagsBeforeDnf then
							TriggerDNF(race, p, "Off-track validation failed")
						end
						return
					end
				end
			end

			local lastCP = rd.CurrentCheckpoint
			if lastCP > 0 and race._checkpointPositions[lastCP] and race._checkpointPositions[cpIndex] then
				local dist = (race._checkpointPositions[lastCP] - race._checkpointPositions[cpIndex]).Magnitude
				local dt = tick() - (rd._lastCheckpointTick > 0 and rd._lastCheckpointTick or tick())
				if dt > 0 and dist > 50 then
					local speed = dist / dt
					if speed > AC.MAX_CHECKPOINT_SPEED then
						rd._speedFlagCount = (rd._speedFlagCount or 0) + 1
						local flagsBeforeDnf = AC.SPEED_FLAGS_BEFORE_DNF or 0
						warn(string.format(
							"[RaceServer] ANTI-CHEAT: %s speed=%.0f studs/s CP%d→CP%d (max %d) — rejected (flag %d/%d)",
							p.Name, speed, lastCP, cpIndex, AC.MAX_CHECKPOINT_SPEED,
							rd._speedFlagCount, flagsBeforeDnf))
						if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
							RaceAdminModule.SendWebhookAntiCheat(p.Name, "SpeedHack",
								string.format("%.0f studs/s between CP%d→CP%d (flag %d/%d)",
									speed, lastCP, cpIndex, rd._speedFlagCount, flagsBeforeDnf))
						end
						if flagsBeforeDnf > 0 and rd._speedFlagCount >= flagsBeforeDnf then
							TriggerDNF(race, p, "Speed validation failed")
						end
						return
					end
				end
			end
			if AC.REQUIRE_FORWARD_HIT and lastCP > 0 then
				local prevPos = race._checkpointPositions[lastCP]
				local thisPos = race._checkpointPositions[cpIndex]
				if prevPos and thisPos and hrp then
					local forwardVec  = thisPos - prevPos
					local approachVec = hrp.Position - prevPos
					if forwardVec.Magnitude > 0 and approachVec.Magnitude > 0 then
						local dot = forwardVec.Unit:Dot(approachVec.Unit)
						local threshold = AC.FORWARD_HIT_DOT_THRESHOLD or 0.5
						if dot < threshold then
							rd._wrongApproachCount = (rd._wrongApproachCount or 0) + 1
							warn(string.format(
								"[RaceServer] ANTI-CHEAT: %s hit CP%d from wrong direction (dot=%.2f < %.2f) — rejected (flag %d)",
								p.Name, cpIndex, dot, threshold, rd._wrongApproachCount))
							if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
								RaceAdminModule.SendWebhookAntiCheat(p.Name, "WrongApproach",
									string.format("CP%d dot=%.2f < %.2f (flag %d)",
										cpIndex, dot, threshold, rd._wrongApproachCount))
							end
							return
						end
					end
				end
			end

			local expectedNext = rd.CurrentCheckpoint + 1
			if expectedNext > total then expectedNext = 1 end

			if cpIndex == expectedNext then
				-- Only accepted hits update the speed-check clock; wrong-direction
				-- brushes must not poison the CP-to-CP dt measurement.
				rd._lastCheckpointTick = tick()
				rd._lastCpTouchTick    = tick()
				rd._lastCutAtProgress = nil
				rd.CurrentCheckpoint = cpIndex
				rd.CheckpointsHit[cpIndex] = true
				rd.CheckpointTimes[rd.CurrentLap * 1000 + cpIndex] =
					race.RaceStartTick > 0 and (tick() - race.RaceStartTick) or 0

				LapUpdate:FireClient(p, {
					RaceId = race.RaceId, Event = "CHECKPOINT_HIT",
					CheckpointIndex = cpIndex, TotalCheckpoints = total,
				})

				if cpIndex == total then
					rd.CurrentLap += 1
					rd.CurrentCheckpoint = 0
					rd.CheckpointsHit = {}
					for i = 1, total do race._checkpointDebounce[p.UserId .. "_" .. i] = nil end

					local now = tick()
					local lapTime = nil
					if rd.LapStartTick > 0 then
						lapTime = now - rd.LapStartTick

						if AC.MIN_LAP_TIME > 0 and lapTime < AC.MIN_LAP_TIME then
							warn(string.format("[RaceServer] ANTI-CHEAT: %s lap %d time %.3fs < min %ds — rejected",
								p.Name, rd.CurrentLap, lapTime, AC.MIN_LAP_TIME))
							if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
								RaceAdminModule.SendWebhookAntiCheat(p.Name, "FastLap",
									string.format("Lap %d in %.3fs (min %ds)",
										rd.CurrentLap, lapTime, AC.MIN_LAP_TIME))
							end
							rd.CurrentLap -= 1
							rd.LapStartTick = now
							return
						end

						rd.LapTimes[#rd.LapTimes + 1] = lapTime
						local isSessionBest = lapTime < rd.BestLapTime
						if isSessionBest then rd.BestLapTime = lapTime end
						if lapTime < race.FastestLap.Time then
							race.FastestLap.UserId = p.UserId
							race.FastestLap.Time = lapTime
							race.FastestLap.Lap = rd.CurrentLap
						end

						local isPersonalBest = false
						if isSessionBest then
							if not rd._savedBestLap or lapTime < rd._savedBestLap then
								isPersonalBest = true
								rd._savedBestLap = lapTime
							end
						end

						if isPersonalBest then
							PersonalBestNotify:FireClient(p, {
								RaceId = race.RaceId,
								LapTime = lapTime,
								Lap = rd.CurrentLap,
							})
							print(string.format("[MX-DEBUG] %s set new PB: %s on lap %d",
								p.Name, RaceUtil.FormatTime(lapTime), rd.CurrentLap))
							-- Write the record NOW, not at EndRace. A PB was previously
							-- only persisted through SaveRaceStats, so it was lost if the
							-- rider left, the race was cancelled, or the server shut down
							-- before results — the "record never showed up" report.
							if RaceDataStoreModule and RaceDataStoreModule.RecordBestLap then
								local _pbPlayer, _pbTime, _pbBike = p, lapTime, rd.SelectedBikeName
								local _pbTrack = race.TrackId
								task.spawn(function()
									pcall(RaceDataStoreModule.RecordBestLap, _pbPlayer, _pbTrack, _pbTime, _pbBike)
								end)
							end
						end

						print(string.format("[MX-DEBUG] %s completed lap %d in %.3fs",
							p.Name, rd.CurrentLap, lapTime))
					end
					rd.LapStartTick = now

					if rd.CurrentLap == race.LapCount - 1 then
						LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "WHITE" })
					end
					if rd.CurrentLap == race.LapCount then
						LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "CHECKERED" })
					end

					LapUpdate:FireClient(p, {
						RaceId = race.RaceId, CurrentLap = rd.CurrentLap, TotalLaps = race.LapCount,
						LapTime = lapTime,
						BestLap = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
					})

					if rd.CurrentLap >= race.LapCount then OnPlayerFinished(race, p) end
				end

			elseif cpIndex ~= rd.CurrentCheckpoint then
				if rd.CurrentCheckpoint == 0 and cpIndex == total then
					return
				end

				local forwardGap  = (cpIndex - expectedNext) % total
				local backwardGap = (rd.CurrentCheckpoint - cpIndex) % total

				-- Wrong-direction is ONLY a checkpoint just behind the rider.
				-- The old backwardGap <= forwardGap test classified any cut that
				-- skipped half the track as "wrong direction" — silent, no cut
				-- counted — which let players cut entire sections penalty-free.
				if backwardGap > 0 and backwardGap <= (RaceConfig.ANTI_CHEAT.WRONG_DIR_MAX_BACK or 3) then
					-- Crossing the finish stripe mid-lap is normal on layouts where
					-- the route passes it (start straight merging into the loop):
					-- ignore silently, no "wrong direction" spam.
					if cpIndex == total then return end
					if tick() - (rd._lastWrongDirTick or 0) > 1.5 then
						rd._lastWrongDirTick = tick()
						RaceStateUpdate:FireClient(p, { RaceId = race.RaceId, Event = "WRONG_DIRECTION" })
						print(string.format("[MX-DEBUG] WRONG-DIR: %s hit CP%d (current %d) — not a cut",
							p.Name, cpIndex, rd.CurrentCheckpoint))
					end
					return
				end

				local skipped = forwardGap
				local maxSkip = RaceConfig.ANTI_CHEAT.MAX_CP_SKIP or 3
				local forgive = RaceConfig.ANTI_CHEAT.SOFT_MISS_FORGIVE or 1

				-- The dedicated finish part is a lap counter, not a cut trap:
				-- touching it with more than the forgivable number of checkpoints
				-- missing does nothing (no lap, no strike, no progress). Cuts are
				-- punished by the real checkpoints instead.
				if race._finishLinePart and cpIndex == total and skipped > forgive then
					return
				end

				if skipped >= 1 and skipped <= total - 1 then
					-- One strike per physical mistake: while the rider's progress
					-- hasn't moved since the last strike, further out-of-order
					-- touches (same panel re-firing, riding past more panels while
					-- stuck) must not stack extra strikes toward the DNF.
					if skipped > forgive and rd._lastCutAtProgress == rd.CurrentCheckpoint then
						rd._lastCpTouchTick = tick()
						return
					end
					if skipped <= forgive then
						-- Clipped past one panel edge at speed: racing-line variance,
						-- not a cut. Progress granted, missed CP counted (position
						-- penalty at results), no banner, no DNF strike.
						rd.MissedCheckpoints += skipped
						rd._lastCheckpointTick = tick()
						rd._lastCpTouchTick    = tick()
						rd.CurrentCheckpoint = cpIndex
						rd.CheckpointsHit[cpIndex] = true
						RaceStateUpdate:FireClient(p, {
							RaceId = race.RaceId, Event = "CHECKPOINT_MISSED", Skipped = skipped,
						})
						if cpIndex == total then
							-- Forgiven miss landed exactly ON the finish: the lap still
							-- counts. No lap time is recorded — a lap with a missed
							-- checkpoint can never set a record.
							rd.CurrentLap += 1
							rd.CurrentCheckpoint = 0
							rd.CheckpointsHit = {}
							for i = 1, total do race._checkpointDebounce[p.UserId .. "_" .. i] = nil end
							rd.LapStartTick = tick()
							if rd.CurrentLap == race.LapCount - 1 then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "WHITE" })
							end
							if rd.CurrentLap == race.LapCount then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "CHECKERED" })
							end
							LapUpdate:FireClient(p, {
								RaceId = race.RaceId, CurrentLap = rd.CurrentLap, TotalLaps = race.LapCount,
								BestLap = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
							})
							if rd.CurrentLap >= race.LapCount then OnPlayerFinished(race, p) end
						elseif cpIndex < expectedNext then
							-- Forgiven miss wrapped past the finish: count the lap.
							rd.CurrentLap += 1
							rd.CheckpointsHit = {}
							rd.CheckpointsHit[cpIndex] = true
							for i = 1, total do race._checkpointDebounce[p.UserId .. "_" .. i] = nil end
							rd.LapStartTick = tick()
							if rd.CurrentLap == race.LapCount - 1 then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "WHITE" })
							end
							if rd.CurrentLap == race.LapCount then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "CHECKERED" })
							end
							LapUpdate:FireClient(p, {
								RaceId = race.RaceId, CurrentLap = rd.CurrentLap, TotalLaps = race.LapCount,
								BestLap = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
							})
							if rd.CurrentLap >= race.LapCount then OnPlayerFinished(race, p) end
						else
							LapUpdate:FireClient(p, {
								RaceId = race.RaceId, Event = "CHECKPOINT_HIT",
								CheckpointIndex = cpIndex, TotalCheckpoints = total,
							})
						end
						return
					end
					rd._lastCutAtProgress = rd.CurrentCheckpoint
					rd.CutCount += 1
					rd.MissedCheckpoints += skipped
					print(string.format("[MX-DEBUG] CUT: %s skipped %d (total cuts: %d)",
						p.Name, skipped, rd.CutCount))

					CutWarning:FireClient(p, {
						RaceId = race.RaceId, CutCount = rd.CutCount,
						MaxCuts = RaceConfig.MAX_CUTS_BEFORE_DNF,
					})

					-- A cut invalidates the lap and (with MAX_CP_SKIP = 0) grants no
					-- course progress, so the rider MUST retry to a previous checkpoint.
					-- CHECKPOINT_MISSED used to fire only on the forgiven path, which is
					-- the one case that does NOT need a retry -- so the prompt never
					-- appeared when it mattered.
					RaceStateUpdate:FireClient(p, {
						RaceId = race.RaceId, Event = "CHECKPOINT_MISSED", Skipped = skipped,
					})

					if rd.CutCount >= RaceConfig.MAX_CUTS_BEFORE_DNF then
						TriggerDNF(race, p, RaceConfig.DNF_REASON.CUTS)
					elseif skipped > maxSkip then
						-- Oversized skip (e.g. riding straight from the start to the
						-- final checkpoint): the cut penalty above stands, but NO course
						-- progress is granted — blocks the cut-to-finish exploit.
						print(string.format("[MX-DEBUG] CUT-REJECTED: %s skipped %d > max %d — no progress",
							p.Name, skipped, maxSkip))
					else
						rd._lastCheckpointTick = tick()
						rd._lastCpTouchTick    = tick()
						rd.CurrentCheckpoint = cpIndex
						rd.CheckpointsHit[cpIndex] = true
						if cpIndex == total then
							-- Cut landed exactly ON the finish: lap counts, cut penalty
							-- already applied above, no lap time recorded.
							rd.CurrentLap += 1
							rd.CurrentCheckpoint = 0
							rd.CheckpointsHit = {}
							for i = 1, total do race._checkpointDebounce[p.UserId .. "_" .. i] = nil end
							rd.LapStartTick = tick()
							if rd.CurrentLap == race.LapCount - 1 then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "WHITE" })
							end
							if rd.CurrentLap == race.LapCount then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "CHECKERED" })
							end
							LapUpdate:FireClient(p, {
								RaceId = race.RaceId, CurrentLap = rd.CurrentLap, TotalLaps = race.LapCount,
								BestLap = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
							})
							if rd.CurrentLap >= race.LapCount then OnPlayerFinished(race, p) end
						elseif cpIndex < expectedNext then
							-- Skip range wrapped past the finish line: count the lap
							-- (cut penalty already applied) so the lap counter stays in sync.
							rd.CurrentLap += 1
							rd.CheckpointsHit = {}
							rd.CheckpointsHit[cpIndex] = true
							for i = 1, total do race._checkpointDebounce[p.UserId .. "_" .. i] = nil end
							rd.LapStartTick = tick()
							if rd.CurrentLap == race.LapCount - 1 then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "WHITE" })
							end
							if rd.CurrentLap == race.LapCount then
								LastLapNotify:FireClient(p, { RaceId = race.RaceId, FlagType = "CHECKERED" })
							end
							LapUpdate:FireClient(p, {
								RaceId = race.RaceId, CurrentLap = rd.CurrentLap, TotalLaps = race.LapCount,
								BestLap = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
							})
							if rd.CurrentLap >= race.LapCount then OnPlayerFinished(race, p) end
						end
					end
				end
			end
		end)

		race._checkpointConnections[#race._checkpointConnections + 1] = conn
	end
end

DisconnectCheckpoints = function(race)
	for _, c in ipairs(race._checkpointConnections) do
		if c.Connected then c:Disconnect() end
	end
	race._checkpointConnections = {}
	race._checkpointDebounce = {}
end

CalculatePositions = function(race)
	local phase = race.Phase
	local isRacing = (phase == PHASE_RACING or phase == PHASE_GRACE_PERIOD)
	local isPreRace = (phase == PHASE_INTERMISSION or phase == PHASE_GATE_PICK or phase == PHASE_COUNTDOWN)

	if not isRacing and not isPreRace then return {} end

	if isPreRace then
		local roster = {}
		local idx = 0
		for userId in pairs(race.Racers) do
			idx += 1
			local p = GetPlayerById(userId)
			roster[#roster + 1] = {
				UserId = userId, Name = p and p.Name or "Unknown",
				Lap = 0, Checkpoint = 0, Progress = 0,
				Finished = false, BestLapTime = nil, TotalTime = 0,
				DNF = false, Position = idx, IsPreRace = true,
			}
		end
		return roster
	end

	local total = #race._checkpointParts
	local cpPositions = race._checkpointPositions
	local list = {}

	for userId, rd in pairs(race.Racers) do
		if not rd.DNF then
			local distToNext = math.huge
			local p = GetPlayerById(userId)
			if p and p.Character then
				local hrp = p.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local nextIdx = rd.CurrentCheckpoint + 1
					if nextIdx > total then nextIdx = 1 end
					local nextPos = cpPositions[nextIdx]
					if nextPos then distToNext = (hrp.Position - nextPos).Magnitude end
				end
			end

			local progress = (rd.CurrentLap * (total + 1)) + rd.CurrentCheckpoint + (1 / math.max(distToNext, 0.1))

			local cpKey = rd.CurrentLap * 1000 + rd.CurrentCheckpoint
			list[#list + 1] = {
				UserId = userId, Name = p and p.Name or "Unknown",
				Lap = rd.CurrentLap, Checkpoint = rd.CurrentCheckpoint,
				Progress = progress, Finished = rd.Finished,
				FinishPosition = rd.FinishPosition,
				BestLapTime = rd.BestLapTime < math.huge and rd.BestLapTime or nil,
				TotalTime = rd.Finished and rd.TotalRaceTime or (tick() - race.RaceStartTick),
				LastCpKey = cpKey,
				LastCpTime = rd.CheckpointTimes[cpKey],
				_checkpointTimes = rd.CheckpointTimes,
				DNF = false,
			}
		end
	end

	table.sort(list, function(a, b)
		if a.Finished ~= b.Finished then return a.Finished end
		if a.Finished and b.Finished then return (a.FinishPosition or 999) < (b.FinishPosition or 999) end
		return a.Progress > b.Progress
	end)

	for pos, e in ipairs(list) do
		e.Position = e.Finished and e.FinishPosition or pos
	end

	for userId, rd in pairs(race.Racers) do
		if rd.DNF then
			local p = GetPlayerById(userId)
			list[#list + 1] = {
				UserId = userId, Name = p and p.Name or "Unknown",
				Lap = rd.CurrentLap, Position = #list + 1,
				Finished = false, DNF = true,
			}
		end
	end

	if race.FinisherData then
		for userId, snap in pairs(race.FinisherData) do
			if not race.Racers[userId] then
				list[#list + 1] = {
					UserId = userId, Name = snap.PlayerName or "Unknown",
					Lap = snap.CurrentLap or 0, Checkpoint = 0,
					Progress = 0, Finished = true,
					FinishPosition = snap.FinishPosition,
					BestLapTime = snap.BestLapTime,
					TotalTime = snap.TotalRaceTime or 0,
					Position = snap.FinishPosition or 999,
					DNF = false,
					_checkpointTimes = snap.CheckpointTimes,
				}
			end
		end
	end

	if race.LeftRacerData then
		for userId, snap in pairs(race.LeftRacerData) do
			if not race.Racers[userId] then
				list[#list + 1] = {
					UserId = userId, Name = snap.Name or "Unknown",
					Lap = snap.Lap or 0, Position = #list + 1,
					Finished = false, DNF = true,
					DNFReason = snap.DNFReason,
				}
			end
		end
	end

	table.sort(list, function(a, b)
		if a.Finished ~= b.Finished then return a.Finished end
		if a.Finished and b.Finished then return (a.FinishPosition or 999) < (b.FinishPosition or 999) end
		if a.DNF ~= b.DNF then return not a.DNF end
		return (a.Progress or 0) > (b.Progress or 0)
	end)
	for pos, e in ipairs(list) do
		e.Position = e.Finished and e.FinishPosition or pos
	end

	return list
end

StartPositionUpdates = function(race)
	print(string.format("[MX-DEBUG] StartPositionUpdates: race=%s tick=%.2f threadExists=%s", race.RaceId, tick(), tostring(race._positionThread ~= nil)))
	if race._positionThread then return end

	local thisGen = (race._positionGen or 0) + 1
	race._positionGen = thisGen
	race._positionThread = task.spawn(function()
		while not race._destroyed and race._positionGen == thisGen do
			local phase = race.Phase
			local active = phase == PHASE_RACING or phase == PHASE_GRACE_PERIOD
				or phase == PHASE_INTERMISSION or phase == PHASE_GATE_PICK or phase == PHASE_COUNTDOWN
			if not active then break end

			if not race.IsPaused then
				local positions = CalculatePositions(race)
				local leaderProgress = positions[1] and positions[1].Progress or 0
				local leaderTime = (positions[1] and not positions[1].IsPreRace and positions[1].TotalTime) or 0

				local payload = {
					RaceId = race.RaceId, Positions = {},
					IsPreRace = positions[1] and positions[1].IsPreRace or false,
				}

				for idx, e in ipairs(positions) do
					local gap = ""
					local gapToNext = ""

					if e.IsPreRace then
						gap = "---"
						gapToNext = "---"
					elseif e.Finished or e.DNF then
						gap = ""
						gapToNext = ""
					elseif e.Position == 1 then
						gap = "LEADER"
						gapToNext = "—"
					elseif leaderProgress > (e.Progress or 0) then
						local leader = positions[1]
						local eKey = e.LastCpKey
						local d = 0
						if eKey and eKey > 0 and e.LastCpTime and leader and leader._checkpointTimes then
							local leaderAtMyCP = leader._checkpointTimes[eKey]
							if leaderAtMyCP then
								d = e.LastCpTime - leaderAtMyCP
							end
						end
						if d < 0 then d = 0 end
						gap = "+" .. RaceUtil.FormatTime(d)

						local prev = positions[idx - 1]
						if prev and not prev.IsPreRace and not prev.DNF then
							local intGap = 0
							if eKey and eKey > 0 and e.LastCpTime and prev._checkpointTimes then
								local prevAtMyCP = prev._checkpointTimes[eKey]
								if prevAtMyCP then
									intGap = e.LastCpTime - prevAtMyCP
								end
							end
							if intGap < 0 then intGap = 0 end
							gapToNext = RaceUtil.FormatGapShort(intGap)
						end
					end

					payload.Positions[#payload.Positions + 1] = {
						Name = e.Name, UserId = e.UserId, Position = e.Position, Lap = e.Lap,
						BestLap = e.BestLapTime and RaceUtil.FormatTime(e.BestLapTime) or "—",
						TotalTime = e.TotalTime and RaceUtil.FormatTime(e.TotalTime) or "—",
						Finished = e.Finished, DNF = e.DNF,
						Gap = gap, GapToNext = gapToNext,
					}
				end

				BroadcastToAll(race, PositionUpdate, payload)

				for _, e in ipairs(positions) do
					if not e.Finished and not e.DNF and not e.IsPreRace then
						local p = GetPlayerById(e.UserId)
						if p then
							PositionUpdate:FireClient(p, {
								RaceId = race.RaceId, YourPosition = e.Position, TotalRacers = #positions,
							})
						end
					end
				end
			end

			task.wait(RaceConfig.UI.LEADERBOARD_UPDATE_INTERVAL)
		end
		if race._positionGen == thisGen then race._positionThread = nil end
	end)
end

StopPositionUpdates = function(race)
	race._positionGen = (race._positionGen or 0) + 1
	-- Clear the handle so StartPositionUpdates can restart after a pause;
	-- the gen bump above makes the old sleeping thread exit on wake.
	race._positionThread = nil
end

StartVehicleAudit = function(race)
	if RaceConfig.ANTI_CHEAT.AUDIT_VEHICLE_ENABLED == false then return end
	local thisGen = (race._auditGen or 0) + 1
	race._auditGen = thisGen
	task.spawn(function()
		local interval = RaceConfig.ANTI_CHEAT.AUDIT_INTERVAL or 2
		while not race._destroyed and race._auditGen == thisGen do
			local phase = race.Phase
			if phase ~= PHASE_RACING and phase ~= PHASE_GRACE_PERIOD then break end
			if not race.IsPaused then
				local AC = RaceConfig.ANTI_CHEAT
				local maxAirborne   = AC.AUDIT_AIRBORNE_TICKS_BEFORE_FLAG or 3
				local rayDist       = AC.AUDIT_GROUND_DISTANCE or 25
				local maxHoriz      = AC.MAX_AUDIT_HORIZONTAL_SPEED or 250
				local maxYJump      = AC.MAX_AUDIT_Y_JUMP or 100
				local flagsBeforeDnf = AC.AUDIT_FLAGS_BEFORE_DNF or 0
				local tag           = AC.TRACK_SURFACE_TAG or "TrackSurface"
				for userId, rd in pairs(race.Racers) do
					if not rd.DNF and not rd.Finished and rd.GateSlot then
						if rd._respawnGraceUntil and tick() < rd._respawnGraceUntil then
							continue
						end
						local p = GetPlayerById(userId)
						local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
						if hrp then
							local hrpPos = hrp.Position

							if AC.REQUIRE_GROUNDED then
								local rayParams = RaycastParams.new()
								rayParams.FilterType = Enum.RaycastFilterType.Include
								rayParams.FilterDescendantsInstances = CollectionService:GetTagged(tag)
								rayParams.IgnoreWater = true
								local rayResult = workspace:Raycast(hrpPos, Vector3.new(0, -rayDist, 0), rayParams)
								if not rayResult then
									rd._airborneTicks = (rd._airborneTicks or 0) + 1
									if rd._airborneTicks >= maxAirborne then
										rd._auditFlagCount = (rd._auditFlagCount or 0) + 1
										rd._airborneTicks = 0
										warn(string.format(
											"[RaceServer] ANTI-CHEAT: %s sustained airborne ~%ds — audit flag %d/%d",
											p.Name, maxAirborne * interval, rd._auditFlagCount, flagsBeforeDnf))
										if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
											RaceAdminModule.SendWebhookAntiCheat(p.Name, "AuditAirborne",
												string.format("airborne ~%ds (flag %d/%d)",
													maxAirborne * interval, rd._auditFlagCount, flagsBeforeDnf))
										end
										if flagsBeforeDnf > 0 and rd._auditFlagCount >= flagsBeforeDnf then
											TriggerDNF(race, p, "Audit validation failed")
										end
									end
								else
									rd._airborneTicks = 0
								end
							end

							if rd._lastAuditPos and (hrpPos - rd._lastAuditPos).Magnitude < 1000 then
								local delta = hrpPos - rd._lastAuditPos
								local horizSpeed = (Vector3.new(delta.X, 0, delta.Z)).Magnitude / interval
								local reason = nil
								if horizSpeed > maxHoriz then
									reason = string.format("horizSpeed=%.0f > %d studs/s", horizSpeed, maxHoriz)
								elseif math.abs(delta.Y) > maxYJump then
									reason = string.format("dY=%.0f > %d studs in %ds", delta.Y, maxYJump, interval)
								end
								if reason then
									rd._auditFlagCount = (rd._auditFlagCount or 0) + 1
									warn(string.format(
										"[RaceServer] ANTI-CHEAT: %s position audit (%s) — flag %d/%d",
										p.Name, reason, rd._auditFlagCount, flagsBeforeDnf))
									if RaceAdminModule and AC.WEBHOOK_VIOLATIONS then
										RaceAdminModule.SendWebhookAntiCheat(p.Name, "AuditPosition",
											string.format("%s (flag %d/%d)", reason, rd._auditFlagCount, flagsBeforeDnf))
									end
									if flagsBeforeDnf > 0 and rd._auditFlagCount >= flagsBeforeDnf then
										TriggerDNF(race, p, "Audit validation failed")
									end
								end
							end
							-- Admin fly mid-race: kick off the bike, every audit tick.
							if IsFlyActive(p) then
								local _fHum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
								if _fHum and _fHum.SeatPart then
									_fHum.Sit = false
								end
								RaceStateUpdate:FireClient(p, {
									RaceId = race.RaceId, Event = "DISMOUNTED_MID_RACE",
									Message = "Admin fly is blocked in races",
								})
							end
							rd._lastAuditPos = hrpPos
						end
					end
				end
			end
			task.wait(interval)
		end
	end)
end

StopVehicleAudit = function(race) race._auditGen = (race._auditGen or 0) + 1 end

AllRacersFinishedOrDNF = function(race)
	for _, rd in pairs(race.Racers) do
		if not rd.Finished and not rd.DNF then return false end
	end
	return true
end

AllRacersDNF = function(race)
	for _, rd in pairs(race.Racers) do
		if not rd.DNF then return false end
	end
	return race._racerCount > 0
end

CancelRace = function(race, reason, silent)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end

	print("[RaceServer] Race CANCELLED: " .. race.RaceId .. " | Reason: " .. (reason or "unknown") .. (silent and " (silent)" or ""))

	if not silent then
		print(string.format("[CANCEL-DBG] t=%.3f broadcast RACE_CANCELLED race=%s", os.clock(), race.RaceId))
		BroadcastToAll(race, RaceStateUpdate, {
			RaceId = race.RaceId, Event = "RACE_CANCELLED", Reason = reason or "Race cancelled",
		})
	end

	for userId in pairs(race.Spectators) do
		local p = GetPlayerById(userId)
		if p then
			SpectateUpdate:FireClient(p, { RaceId = race.RaceId, Event = "FORCE_EXIT_SPECTATE" })
		end
	end

	SetPhase(race, PHASE_FINISHED)
	StopPositionUpdates(race)
	StopVehicleAudit(race)
	SetGateRaceActive(race, false)
	DisconnectCheckpoints(race)
	StopFalseStartMonitor(race)
	DestroyAllHighlights(race)
	race._debugCancelRestore = true
	print(string.format("[CANCEL-DBG] t=%.3f calling CleanupRace race=%s", os.clock(), race.RaceId))
	CleanupRace(race)
end

OnPlayerFinished = function(race, player)
	local rd = race.Racers[player.UserId]
	if not rd or rd.Finished or rd.DNF then return end

	rd.Finished = true
	rd.TotalRaceTime = tick() - race.RaceStartTick
	rd.FinishPosition = #race.FinishOrder + 1
	race.FinishOrder[#race.FinishOrder + 1] = player.UserId

	if race.Spectators then
		for _sid in pairs(race.Spectators) do
			local _sp = GetPlayerById(_sid)
			if _sp then SpectateUpdate:FireClient(_sp, { RaceId = race.RaceId, Event = "TARGET_LEFT", UserId = player.UserId }) end
		end
	end

	race.FinisherData = race.FinisherData or {}
	race.FinisherData[player.UserId] = {
		PlayerName        = player.Name,
		FinishPosition    = rd.FinishPosition,
		TotalRaceTime     = rd.TotalRaceTime,
		BestLapTime       = rd.BestLapTime,
		LapTimes          = rd.LapTimes,
		CurrentLap        = rd.CurrentLap,
		MissedCheckpoints = rd.MissedCheckpoints,
		CutCount          = rd.CutCount,
		FalseStart        = rd.FalseStart,
		SelectedBikeName  = rd.SelectedBikeName,
		CheckpointTimes   = rd.CheckpointTimes,
	}

	print(string.format("[RaceServer] %s finished %s in %s",
		player.Name, RaceUtil.FormatPosition(rd.FinishPosition), RaceUtil.FormatTime(rd.TotalRaceTime)))

	LapUpdate:FireClient(player, {
		RaceId = race.RaceId, Event = "FINISHED", Position = rd.FinishPosition,
		TotalTime = RaceUtil.FormatTime(rd.TotalRaceTime),
		BestLap = rd.BestLapTime < math.huge and RaceUtil.FormatTime(rd.BestLapTime) or "—",
	})

	RaceFinishedEvent:FireClient(player, {
		RaceId = race.RaceId, TrackName = race.TrackName, Laps = race.LapCount,
		Results = { {
			PlayerName = player.Name, UserId = player.UserId,
			Position = rd.FinishPosition, OriginalPosition = rd.FinishPosition,
			TotalTime = RaceUtil.FormatTime(rd.TotalRaceTime),
			BestLap = rd.BestLapTime < math.huge and RaceUtil.FormatTime(rd.BestLapTime) or "—",
			Laps = rd.CurrentLap or race.LapCount, DNF = false,
			Cuts = rd.MissedCheckpoints or 0, PositionPenalty = 0,
		} },
		FastestLap = nil,
	})

	BroadcastToAll(race, RaceStateUpdate, {
		RaceId = race.RaceId, Event = "PLAYER_FINISHED",
		PlayerName = player.Name, Position = RaceUtil.FormatPosition(rd.FinishPosition),
		TotalTime = RaceUtil.FormatTime(rd.TotalRaceTime),
	})

	if #race.FinishOrder == 1 then
		race.WinnerUserId = player.UserId
		race.GraceStartTick = tick()
		SetPhase(race, PHASE_GRACE_PERIOD)
		StartGraceTimer(race)

		pcall(function()
			local TextChatService = game:GetService("TextChatService")
			local ch = TextChatService:FindFirstChild("TextChannels")
				and TextChatService.TextChannels:FindFirstChild("RBXSystem")
			if ch then
				ch:DisplaySystemMessage(string.format(
					"🏁 <b>%s</b> won the race on <b>%s</b> with a time of <b>%s</b>!",
					player.Name, race.TrackName or "?", RaceUtil.FormatTime(rd.TotalRaceTime)))
			end
		end)
	end

	if AllRacersFinishedOrDNF(race) then EndRace(race) end
end

TriggerDNF = function(race, player, reason)
	local rd = race.Racers[player.UserId]
	if not rd or rd.Finished or rd.DNF then return end

	rd.DNF = true
	rd.DNFReason = reason or RaceConfig.DNF_REASON.MANUAL
	rd.TotalRaceTime = tick() - (race.RaceStartTick > 0 and race.RaceStartTick or tick())
	race.DNFList[#race.DNFList + 1] = player.UserId

	local _dnfChar = player and player.Character
	local _dnfHuman = _dnfChar and _dnfChar:FindFirstChildOfClass("Humanoid")
	if _dnfHuman then
		if rd._bikeSeat and rd._bikeSeat.Parent then
			_dnfHuman.Sit = false
		end
		_dnfHuman.PlatformStand = false
		pcall(function() _dnfHuman:ChangeState(Enum.HumanoidStateType.GettingUp) end)
	end
	task.wait(0.1)
	if rd._bikeModel and rd._bikeModel.Parent then
		DetachCountdownGateWeld(rd)
		rd._bikeModel:PivotTo(CFrame.new(0, 10000, 0))
		task.wait(0.5)
	end

	DestroyRaceBike(rd)

	task.delay(0.5, function()
		if race and not race._destroyed and player and player.Parent then
			TeleportToExitSpawn(player, race)
		end
	end)

	local reasonText = reason or "Did not finish"
	print("[RaceServer] DNF: " .. player.Name .. " — " .. reasonText)

	DNFNotify:FireClient(player, { RaceId = race.RaceId, Reason = reasonText })
	PenaltyNotify:FireClient(player, {
		RaceId = race.RaceId, Type = RaceConfig.PENALTY.DNF, Reason = reasonText,
	})
	BroadcastToAll(race, RaceStateUpdate, {
		RaceId = race.RaceId, Event = "PLAYER_DNF",
		PlayerName = player.Name, Reason = reasonText,
	})

	RemoveGateHighlight(race, player.UserId)

	if AllRacersDNF(race) then
		print("[MX-DEBUG] All racers DNF'd — cancelling race instead of showing results")
		CancelRace(race, "All racers DNF'd")
		return
	end

	task.delay(2, function()
		if not race or race._destroyed or race.Phase == PHASE_FINISHED then return end
		if not player or not player.Parent then return end
		-- Kicked/removed players already ran full client ResetState; auto-spectating
		-- them desyncs PlayerSpectateMap + collision group until race cleanup.
		local _rdNow = race.Racers[player.UserId]
		if not _rdNow or _rdNow._skipAutoSpectate then return end

		local activeRacers = {}
		for _, p in ipairs(GetRacerPlayers(race)) do
			local r = race.Racers[p.UserId]
			if r and not r.DNF and not r.Finished then activeRacers[#activeRacers + 1] = p end
		end

		if #activeRacers > 0 then
			AddSpectator(race, player)

			local leaderId, leaderProg = nil, -1
			for _, p in ipairs(activeRacers) do
				local r = race.Racers[p.UserId]
				local prog = (r.CurrentLap or 0) * 100 + (r.CurrentCheckpoint or 0)
				if prog > leaderProg then
					leaderProg = prog
					leaderId = p.UserId
				end
			end

			local leader = GetPlayerById(leaderId)
			if leader then
				SpectateUpdate:FireClient(player, {
					RaceId = race.RaceId, TargetUserId = leader.UserId, TargetName = leader.Name,
				})
			end
			RaceStateUpdate:FireClient(player, { RaceId = race.RaceId, Event = "DNF_SPECTATE" })
		else
			print("[MX-DEBUG] DNF with no active racers — teleporting to exit spawn")
			TeleportToExitSpawn(player, race)
			RaceStateUpdate:FireClient(player, { RaceId = race.RaceId, Event = "DNF_TELEPORTED" })
		end
	end)

	if AllRacersFinishedOrDNF(race) then EndRace(race) end
end

-- Shared rollback-point solver for retry and mid-race respawn.
-- Checkpoint panels are ~55-66 studs wide, ~44 tall and 2 thick, so the part's
-- CENTROID hangs ~20 studs above the dirt and is not guaranteed to sit over the
-- racing line. Both rollback paths used to guess from that centroid -- retry
-- raycast down with almost nothing filtered out, respawn did not raycast at all
-- and simply dropped the character 25 studs up -- which is how riders ended up
-- off the track and on terrain.
--
-- Builders can override any panel by parenting a Part or Attachment named
-- "RespawnPoint" to the checkpoint; its CFrame is used verbatim.
local function ResolveCheckpointSpawn(race, cpIndex, ignoreList)
	local cpPart = race._checkpointParts and race._checkpointParts[cpIndex]
	if not cpPart then return nil end

	local marker = cpPart:FindFirstChild("RespawnPoint")
	if marker then
		if marker:IsA("BasePart") then return marker.CFrame end
		if marker:IsA("Attachment") then return marker.WorldCFrame end
	end

	local ignore = { cpPart }
	for _, part in ipairs(race._checkpointParts) do ignore[#ignore + 1] = part end
	if race._finishLinePart then ignore[#ignore + 1] = race._finishLinePart end
	for _, inst in ipairs(ignoreList or {}) do
		if inst then ignore[#ignore + 1] = inst end
	end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore
	-- Trigger volumes and decor are non-collidable: they are not ground.
	rp.RespectCanCollide = true

	local origin = cpPart.Position
	local hit = workspace:Raycast(origin, Vector3.new(0, -200, 0), rp)
	if not hit then
		-- Panel centroid sits below the surface (embedded in a berm/jump face):
		-- probe again from well above it.
		hit = workspace:Raycast(origin + Vector3.new(0, 150, 0), Vector3.new(0, -450, 0), rp)
	end

	local groundY
	if hit then
		groundY = hit.Position.Y
	else
		-- Last resort: the panel's WORLD-space bottom. The old code used
		-- Size.Y * 0.5, which is only correct for an unrotated part.
		local cf, sz = cpPart.CFrame, cpPart.Size
		local halfHeight = 0.5 * (math.abs(cf.XVector.Y) * sz.X
			+ math.abs(cf.YVector.Y) * sz.Y
			+ math.abs(cf.ZVector.Y) * sz.Z)
		groundY = origin.Y - halfHeight
		warn(string.format("[RaceServer] ResolveCheckpointSpawn: no ground under CP%d — using panel base", cpIndex))
	end

	local pos = Vector3.new(origin.X, groundY + 4, origin.Z)

	-- Face the NEXT checkpoint. Use the RUNTIME array length: the config list
	-- (_trackData.CheckpointNames) is wrong once panels are compacted, rotated
	-- to the race's start, or a finish part is appended, so the old
	-- #race._trackData.CheckpointNames could point the bike at the wrong panel.
	local runtimeTotal = #race._checkpointParts
	local nextIdx = cpIndex + 1
	if runtimeTotal > 0 and nextIdx > runtimeTotal then nextIdx = 1 end
	local nextPos = race._checkpointPositions and race._checkpointPositions[nextIdx]
	local face = nextPos and (nextPos - pos) or cpPart.CFrame.LookVector
	face = Vector3.new(face.X, 0, face.Z)
	face = face.Magnitude > 0.01 and face.Unit or Vector3.zAxis

	return CFrame.lookAt(pos, pos + face)
end

HandleRetry = function(race, player)
	local rd = race.Racers[player.UserId]
	if not rd then return false, "Not in this race" end
	if not RaceConfig.RETRY.ENABLED then return false, "Retry disabled" end
	if rd.Finished or rd.DNF then return false, "Cannot retry — race over for you" end

	local phase = race.Phase
	if phase ~= PHASE_RACING and phase ~= PHASE_GRACE_PERIOD then
		return false, "Retry only available during racing"
	end

	local now = tick()
	local cooldown = RaceConfig.RETRY.COOLDOWN or 0.2
	if rd._lastRetryTick > 0 and (now - rd._lastRetryTick) < cooldown then
		return false, "Retry cooldown"
	end
	rd._lastRetryTick = now
	-- Retrying resets the mistake: the next oversized cut is a new event.
	rd._lastCutAtProgress = nil

	local maxRetries = RaceConfig.RETRY.MAX_RETRIES or 3
	if (rd._retryCount or 0) >= maxRetries then
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = "RETRY_BLOCKED",
			Reason = string.format("%d/%d retries used", maxRetries, maxRetries),
		})
		return false, string.format("%d/%d retries used", maxRetries, maxRetries)
	end
	rd._retryCount = (rd._retryCount or 0) + 1
	RaceStateUpdate:FireClient(player, {
		RaceId = race.RaceId, Event = "RETRY_USED", Count = rd._retryCount, Max = maxRetries,
	})

	local retryCP = rd.CurrentCheckpoint
	-- Crossing the finish line resets CurrentCheckpoint to 0; a retry right
	-- after must roll back to the FINAL checkpoint, not the start gate.
	if retryCP == 0 and rd.CurrentLap > 0 then
		-- Last REAL checkpoint in the (possibly rotated) runtime array — the
		-- config list length is wrong when panels are missing or a finish
		-- line is appended.
		retryCP = #race._checkpointParts - (race._finishLinePart and 1 or 0)
	end
	if retryCP > 0 then
		local cpIndexRetry = retryCP
		local cpPart = race._checkpointParts[cpIndexRetry]
		-- Missing CP part in Workspace (e.g. deleted panel): fall back to the
		-- nearest earlier checkpoint that still exists.
		if not cpPart then
			for back = cpIndexRetry - 1, 1, -1 do
				if race._checkpointParts[back] then
					cpIndexRetry = back
					cpPart = race._checkpointParts[back]
					break
				end
			end
		end
		if cpPart and rd._bikeModel and rd._bikeModel.Parent then
			-- Resolve the destination BEFORE dismounting: if the checkpoint has no
			-- usable ground we abort with the rider still on the bike rather than
			-- stranding them on foot mid-race.
			local cf = ResolveCheckpointSpawn(race, cpIndexRetry, { rd._bikeModel, player.Character })
			if not cf then
				rd._retryCount = math.max(0, (rd._retryCount or 1) - 1)
				warn(string.format("[RaceServer] Retry: no rollback point for CP%d (%s) — aborted",
					cpIndexRetry, player.Name))
				return false, "No rollback point at that checkpoint"
			end
			local _pos = cf.Position

			DetachCountdownGateWeld(rd)
			-- Teleporting the bike with the rider still seated corrupts the
			-- chassis (dead throttle after retry). Dismount, move the bike,
			-- re-seat after — the fresh SeatWeld re-arms the chassis.
			do
				local _hPre = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if _hPre and _hPre.SeatPart then
					_hPre.Sit = false
					task.wait(0.2)
				end
			end
			-- Stream the destination in before moving the bike there.
			pcall(function()
				player:RequestStreamAroundAsync(_pos, 2)
			end)
			rd._bikeModel:PivotTo(cf)
			local primary = rd._bikeModel.PrimaryPart
			if primary then
				pcall(function() primary:SetNetworkOwner(nil) end)
				primary.AssemblyLinearVelocity  = Vector3.zero
				primary.AssemblyAngularVelocity = Vector3.zero
			end
			local _balPart   = rd._bikeModel:FindFirstChild("bal", true)
			local _leanGyro  = _balPart and _balPart:FindFirstChild("LeanGyro")
			local _trip      = rd._bikeModel:FindFirstChild("TripleTreeHinge", true)
			local _steerGyro = _trip and _trip:FindFirstChild("SteeringGyro")
			local _rSection2 = rd._bikeModel:FindFirstChild("RearSection")
			local _rAxle = _rSection2 and _rSection2:FindFirstChild("Axle")
			local _rStab = _rAxle and _rAxle:FindFirstChild("Stabilizer")
			local _fSection2 = rd._bikeModel:FindFirstChild("FrontSection")
			local _fAxle = _fSection2 and _fSection2:FindFirstChild("Axle")
			local _fStab = _fAxle and _fAxle:FindFirstChild("Stabilizer")
			local _gyroRestore = {}
			for _, _g in ipairs({ _leanGyro, _steerGyro, _rStab, _fStab }) do
				if _g and _g:IsA("BodyGyro") then
					_gyroRestore[#_gyroRestore + 1] = { _g, _g.MaxTorque }
				end
			end
			FreezeBikePhysics(rd._bikeModel)
			task.wait()
			FreezeBikePhysics(rd._bikeModel)
			if primary then
				pcall(function() primary:SetNetworkOwner(player) end)
			end
			-- Bikes need a beat for physics to settle after a teleport; seating
			-- instantly is what corrupted the chassis. Anchor the rider once above
			-- the seat (repositioning every 0.1s read as constant jumping) and
			-- release when the bike is still (min 0.8s, max 2s).
			do
				local _hrpHold = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local _wasAnchored = _hrpHold and _hrpHold.Anchored or false
				if _hrpHold then
					_hrpHold.CFrame = cf + Vector3.new(0, 6, 0)
					_hrpHold.AssemblyLinearVelocity = Vector3.zero
					_hrpHold.Anchored = true
				end
				local _holdStart = os.clock()
				while os.clock() - _holdStart < 2 do
					if race._destroyed or race.Phase == PHASE_FINISHED or rd.DNF then break end
					local _prim = rd._bikeModel and rd._bikeModel.PrimaryPart
					if os.clock() - _holdStart >= 0.8 and _prim
						and _prim.AssemblyLinearVelocity.Magnitude < 2 then
						break
					end
					task.wait(0.1)
				end
				if _hrpHold and _hrpHold.Parent then
					_hrpHold.Anchored = _wasAnchored
				end
			end
			local _vSeat = rd._bikeSeat
			if _vSeat and _vSeat:IsA("VehicleSeat") and player.Character then
				local _h = player.Character:FindFirstChildOfClass("Humanoid")
				if _h and _vSeat.Occupant ~= _h then
					SeatPlayerClean(player, _vSeat, _h)
				end
			end
			task.wait()
			do
				-- Rider was off the bike and Sit didn't take (dead humanoid,
				-- streaming distance): bring the character to the bike too.
				local _h2 = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if _h2 and _vSeat and _vSeat.Occupant ~= _h2 then
					local _hrp = player.Character:FindFirstChild("HumanoidRootPart")
					if _hrp then _hrp.CFrame = cf + Vector3.new(0, 4, 0) end
					SeatPlayerClean(player, _vSeat, _h2)
				end
			end
			if _vSeat then
				_vSeat.Throttle = 0
				_vSeat.Steer = 0
			end
			for _, _entry in ipairs(_gyroRestore) do
				local _g, _mt = _entry[1], _entry[2]
				if _g and _g.Parent then _g.MaxTorque = _mt end
			end
			RaceStateUpdate:FireClient(player, {
				RaceId = race.RaceId, Event = "CONTROLS_UNLOCKED",
			})
		elseif cpPart then
			-- Ground-corrected: raw panel CFrame drops the bike ~20 studs up,
			-- rotated across the track.
			local _gcf = GroundedCheckpointCFrame(race, cpIndexRetry)
			if _gcf then
				TeleportToCFrame(player, _gcf)
			else
				TeleportToPart(player, cpPart, 5)
			end
		else
			warn("[RaceServer] Retry: no CP part for " .. player.Name)
			return false, "No retry target"
		end
	else
		local gatePart = rd.GateSlot and race._gateSlotParts and race._gateSlotParts[rd.GateSlot]
		if gatePart then
			if player.Character then
				local _h = player.Character:FindFirstChildOfClass("Humanoid")
				if _h then _h.Sit = false end
			end
			print("[MX-DEBUG] Retry CP0: RaceBikes before destroy=" .. #workspace.RaceBikes:GetChildren())
			DestroyRaceBike(rd)
			task.wait()
			print("[MX-DEBUG] Retry CP0: RaceBikes after destroy=" .. #workspace.RaceBikes:GetChildren())
			local _ok, _err = SpawnAerialBike(race, player, gatePart)
			print("[MX-DEBUG] Retry CP0: RaceBikes after spawn=" .. #workspace.RaceBikes:GetChildren())
			if _ok and rd._bikeModel and rd._bikeModel.Parent then
				local _cf = rd._bikeModel:GetPivot() * CFrame.Angles(0, math.pi, 0)
				rd._bikeModel:PivotTo(_cf)
				local _p = rd._bikeModel.PrimaryPart
				if _p then
					_p.AssemblyLinearVelocity = Vector3.zero
					_p.AssemblyAngularVelocity = Vector3.zero
				end
				local _alignRef  = rd._aerialAlign
				local _attachRef = rd._aerialAttachment
				rd._aerialAlign = nil
				rd._aerialAttachment = nil
				task.delay(0.5, function()
					if _alignRef  and _alignRef.Parent  then _alignRef:Destroy()  end
					if _attachRef and _attachRef.Parent then _attachRef:Destroy() end
				end)
				RaceStateUpdate:FireClient(player, { RaceId = race.RaceId, Event = "CONTROLS_UNLOCKED" })
			end
			if not _ok then
				warn(string.format("[Retry] Aerial spawn failed for %s: %s — fallback TP", player.Name, tostring(_err)))
				local _fb = race._stagingArea
				if _fb then TeleportToPart(player, _fb, 5) end
			end
		else
			local _fb = race._stagingArea
			if _fb then TeleportToPart(player, _fb, 5) else return false, "No retry target" end
		end
	end

	if RaceConfig.RETRY.COUNTS_AS_CUT then
		rd.CutCount += 1
		rd.MissedCheckpoints += 1
	end

	if (RaceConfig.RETRY.TIME_PENALTY or 0) > 0 then
		rd.LapStartTick -= RaceConfig.RETRY.TIME_PENALTY
	end

	print(string.format("[MX-DEBUG] Retry: %s teleported to CP%d",
		player.Name, rd.CurrentCheckpoint))
	return true, "Retried to CP" .. rd.CurrentCheckpoint
end

StartGraceTimer = function(race)
	if race._graceThread then return end

	local duration = race._trackData.GraceTimerSeconds or RaceConfig.TIMING.GRACE_PERIOD_DURATION
	print("[MX-DEBUG] Grace timer started — duration:", duration, "s")

	race._graceThread = task.spawn(function()
		local remaining = duration
		while remaining > 0 and not race._destroyed and race.Phase ~= PHASE_FINISHED do
			task.wait(1)
			remaining -= 1
			if remaining > 0 then
				for _userId, _rd in pairs(race.Racers) do
					if not _rd.Finished and not _rd.DNF then
						local _p = GetPlayerById(_userId)
						if _p then
							CountdownUpdate:FireClient(_p, {
								RaceId = race.RaceId, Event = "GRACE_TIMER", Remaining = remaining,
							})
						end
					end
				end
			end
		end

		if race._destroyed or race.Phase == PHASE_FINISHED then return end

		for userId, rd in pairs(race.Racers) do
			if not rd.Finished and not rd.DNF then
				local p = GetPlayerById(userId)
				if p then TriggerDNF(race, p, RaceConfig.DNF_REASON.TIMEOUT) end
			end
		end
		EndRace(race)
	end)
end

local PhaseToStatusMap = {
	[PHASE_INTERMISSION] = RaceConfig.STATUS.WAITING,
	[PHASE_GATE_PICK]    = RaceConfig.STATUS.GATE,
	[PHASE_COUNTDOWN]    = RaceConfig.STATUS.STARTING,
	[PHASE_RACING]       = RaceConfig.STATUS.RACING,
	[PHASE_GRACE_PERIOD] = RaceConfig.STATUS.GRACE,
	[PHASE_FINISHED]     = RaceConfig.STATUS.FINISHED,
}

SetPhase = function(race, newPhase)
	print("[MX-DEBUG] Race", race.RaceId, "→ phase:", newPhase)
	race.Phase = newPhase
	race.Status = PhaseToStatusMap[newPhase] or newPhase
	RacePhaseUpdate:FireAllClients({ RaceId = race.RaceId, Phase = newPhase, Status = race.Status })
	if newPhase ~= PHASE_INTERMISSION and newPhase ~= PHASE_GATE_PICK then
		RaceAnnounceClose:FireAllClients({ RaceId = race.RaceId })
	end
	NotifyAll(race)
end

local function BroadcastTimerLoop(race, duration, eventName, shouldStopFn)
	local remaining = duration
	while remaining > 0 and not race._destroyed and race.Phase ~= PHASE_FINISHED do
		BroadcastToAll(race, CountdownUpdate, {
			RaceId = race.RaceId, Event = eventName, Remaining = remaining,
		})
		task.wait(1)
		remaining -= 1
		if shouldStopFn and shouldStopFn() then break end
	end
end

StartIntermission = function(race)
	if race._destroyed then return end
	-- A RESTART re-enters intermission: clear the previous FORCE START so the
	-- rerun uses the normal gate-pick / pitboard timings again.
	race._forceStart = false
	SetPhase(race, PHASE_INTERMISSION)
	StartPositionUpdates(race)

	task.spawn(function()
		if race.HostType == "player" then
			race._hostBeginSignaled = false
			race._lastActivity = os.clock()
			BroadcastToAll(race, RaceStateUpdate, {
				RaceId = race.RaceId, Event = "WAITING_FOR_HOST",
				HostPlayerId = race.HostPlayerId,
			})
			while not race._destroyed and race.Phase == PHASE_INTERMISSION and not race._hostBeginSignaled do
				-- The old 60s SILENT cancel was the "BEGIN does nothing" bug:
				-- hosts waiting for friends had the race die under them with no
				-- message, and every later BEGIN press hit a dead race. Five
				-- minutes now, and loud, so the client resets and the host knows.
				if os.clock() - (race._lastActivity or os.clock()) > 300 then
					CancelRace(race, "Race closed — host was idle for 5 minutes", false)
					return
				end
				task.wait(0.5)
			end
		else
			local _dur = RaceConfig.TIMING.INTERMISSION_DURATION
			local _remaining = _dur
			while _remaining > 0 and not race._destroyed and race.Phase == PHASE_INTERMISSION do
				if race._racerCount < 1 then
					_remaining = _dur
				end
				BroadcastToAll(race, CountdownUpdate, {
					RaceId = race.RaceId, Event = "ENTRY_TIMER", Remaining = _remaining,
				})
				task.wait(1)
				if race._racerCount >= 1 then
					_remaining -= 1
				end
			end
		end
		if race._destroyed or race.Phase ~= PHASE_INTERMISSION then return end

		if race._racerCount < RaceConfig.TIMING.MIN_RACERS_TO_START then
			print("[MX-DEBUG] Not enough racers:", race._racerCount, "/", RaceConfig.TIMING.MIN_RACERS_TO_START)
			BroadcastToAll(race, RaceStateUpdate, {
				RaceId = race.RaceId, Event = "NOT_ENOUGH_RACERS",
				Reason = string.format("Waiting for more racers (%d/%d)",
					race._racerCount, RaceConfig.TIMING.MIN_RACERS_TO_START),
			})

			if race.HostType == "server" then
				StartIntermission(race)
			else
				CleanupRace(race)
			end
			return
		end

		StartGateSelect(race)
	end)
end

StartGateSelect = function(race)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end
	HandleOverflow(race)
	SetPhase(race, PHASE_GATE_PICK)

	local _preGate = race._gateModel
	if _preGate then
		local _preTrig = _preGate:FindFirstChild("RaceTrigger", true)
		if _preTrig and _preTrig:IsA("BindableEvent") then _preTrig:Fire("RESET_FULL") end
	end
	race._gateDropped = false
	race._greenReleased = false
	for _, _rd in pairs(race.Racers) do
		_rd._weldInFlight = nil
		_rd._landWeldPending = nil
	end
	-- Race is past the join window: pull its announce card everywhere.
	RaceAnnounceClose:FireAllClients({ RaceId = race.RaceId })

	SetGateRaceActive(race, true)

	BroadcastToAll(race, RaceStateUpdate, {
		RaceId = race.RaceId, Event = "GATE_SELECT_START",
		GateCount = #race._trackData.GateSlotNames,
		GateSlots = PackGateSlots(race),
		Duration = RaceConfig.TIMING.GATE_PICK_DURATION,
		HostPlayerId = race.HostPlayerId,
		HostType = race.HostType,
	})

	StartGateZoneMonitor(race)

	task.spawn(function()
		race._endGatePickSignaled = false
		-- FORCE START skips the whole gate-pick window: AutoAssignGates below
		-- gives every unassigned racer a gate and spawns their bike.
		if not race._forceStart then
			BroadcastTimerLoop(race, RaceConfig.TIMING.GATE_PICK_DURATION, "GATE_SELECT_TIMER",
				function()
					if race._endGatePickSignaled then return true end
					for _, rd in pairs(race.Racers) do
						if not rd.GateSlot then return false end
					end
					return race._racerCount > 0
				end)
		end

		if race._destroyed or race.Phase == PHASE_FINISHED then return end
		race._gatePickGraceUntil = tick() + 0.25
		AutoAssignGates(race)
		-- FORCE START also bypasses the host's BEGIN COUNTDOWN press.
		if race.HostType == "player" and not race._forceStart then
			race._hostCountdownSignaled = false
			race._lastActivity = os.clock()
			BroadcastToAll(race, RaceStateUpdate, {
				RaceId = race.RaceId, Event = "COUNTDOWN_READY",
				HostPlayerId = race.HostPlayerId,
			})
			while not race._destroyed and race.Phase ~= PHASE_FINISHED and not race._hostCountdownSignaled do
				if os.clock() - (race._lastActivity or os.clock()) > 60 then
					CancelRace(race, "Host idle (pre-race timeout)", true)
					return
				end
				task.wait(0.5)
			end
			if race._destroyed then return end
		end
		StartCountdown(race)
	end)
end

StartCountdown = function(race)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end
	SetPhase(race, PHASE_COUNTDOWN)
	do
		local _g = race._gateModel
		if _g then
			local _t = _g:FindFirstChild("RaceTrigger", true)
			if _t and _t:IsA("BindableEvent") then _t:Fire("RESET_FULL") end
		end
	end
	LockRacersOnGates(race)

	race._countdownBikeAnchors = {}
	local _landDeadline = os.clock() + 10
	while os.clock() < _landDeadline do
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end
		local _allDone = true
		local _expectBikes = 0
		for userId, _rd in pairs(race.Racers) do
			if not _rd.DNF then
				_expectBikes = _expectBikes + 1
				if not _rd._countdownAnchored then
					if _rd._bikeModel and _rd._bikeModel.Parent then
						local _primary = _rd._bikeModel.PrimaryPart
						if _primary and _rd.GateSlot and race._gateSlotParts and race._gateSlotParts[_rd.GateSlot] then
							local _gateY = race._gateSlotParts[_rd.GateSlot].Position.Y
							local _v = _primary.AssemblyLinearVelocity
							if (_primary.Position.Y - _gateY <= 3) and (_v.Y > -8) then
								if not _rd._weldInFlight then
									local _wRd, _wId, _wBike = _rd, userId, _rd._bikeModel
									task.spawn(function()
										if _wRd._bikeModel == _wBike and _wBike and _wBike.Parent then
											WeldOneBikeToGate(race, _wRd, _wId)
										end
									end)
								end
								_allDone = false
								print(string.format("[MX-DEBUG] Touchdown anchor: userId=%d", userId))
							else
								_allDone = false
							end
						else
							_allDone = false
						end
					else
						_allDone = false
					end
				end
			end
		end
		if _allDone and _expectBikes > 0 then break end
		task.wait()
	end

	local _fallbackCount = 0
	local _airborneCount = 0
	for userId, _rd in pairs(race.Racers) do
		if not _rd.DNF and not _rd._countdownAnchored then
			local _bikeModel = _rd._bikeModel
			local _primary = _bikeModel and _bikeModel.Parent and _bikeModel.PrimaryPart
			local _gateSlot = _rd.GateSlot and race._gateSlotParts and race._gateSlotParts[_rd.GateSlot]
			if _primary and _gateSlot and (_primary.Position.Y - _gateSlot.Position.Y > 3) then
				FreezeBikePhysics(_bikeModel)
				_rd._countdownAnchorMap = SetBikeAnchored(_bikeModel, true)
				_rd._countdownAnchored = true
				race._countdownBikeAnchors = race._countdownBikeAnchors or {}
				race._countdownBikeAnchors[#race._countdownBikeAnchors + 1] = true
				_airborneCount = _airborneCount + 1
				print(string.format("[MX-DEBUG] fallback-airborne userId=%d", userId))
			elseif WeldOneBikeToGate(race, _rd, userId) then
				_fallbackCount = _fallbackCount + 1
			end
		end
	end
	print(string.format("[MX-DEBUG] Land-detect exit: anchored=%d deadlineFallback=%d airborneAnchored=%d deadlineReached=%s", #race._countdownBikeAnchors, _fallbackCount, _airborneCount, tostring(os.clock() >= _landDeadline)))

	task.delay(1, function()
		if not race._destroyed and race.Phase == PHASE_COUNTDOWN then
			StartFalseStartMonitor(race)
		end
	end)

	task.spawn(function()
		local raceId = race.RaceId
		local function BC(d)
			d.RaceId = raceId
			BroadcastToAll(race, CountdownUpdate, d)
		end

		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end

		-- Server races normally hold a pitboard countdown before the lights.
		-- FORCE START is an explicit "start it now", so it skips straight to RED.
		if race.HostType ~= "player" and not race._forceStart then
			local _pit = RaceConfig.TIMING.PITBOARD_DURATION or 15
			BC({ Event = "PITBOARD", Seconds = _pit }); task.wait(_pit)
			if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end
		end
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end
		BC({ Event = "LIGHT", Color = "RED" }); task.wait(1)
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end

		BC({ Event = "FINAL_COUNTDOWN", Number = 3 }); task.wait(1)
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end

		BC({ Event = "LIGHT", Color = "YELLOW" })
		BC({ Event = "FINAL_COUNTDOWN", Number = 2 }); task.wait(1)
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end

		BC({ Event = "FINAL_COUNTDOWN", Number = 1 }); task.wait(1)
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end

		print("[MX-DEBUG] Pre-green validation for race", race.RaceId)
		local dnfCount = ValidateRacersAtGates(race)
		if dnfCount > 0 then print("[MX-DEBUG]", dnfCount, "racers DNF'd at validation") end

		BC({ Event = "LIGHT", Color = "GREEN" })
		BC({ Event = "FINAL_COUNTDOWN", Number = 0 })
		StopFalseStartMonitor(race)

		task.wait(RaceConfig.TIMING.LATENCY_BUFFER)
		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end
		-- Blocks late WeldOneBikeToGate calls (wrong-gate 0.4s delay, late Seated
		-- replication) from re-bolting a bike after release.
		race._greenReleased = true
		UnlockRacers(race)

		for userId, rd in pairs(race.Racers) do
			rd._weldInFlight = nil
			if rd._bikeModel and rd._bikeModel.Parent then
				local primary = rd._bikeModel.PrimaryPart
				if primary and primary.Parent then
					local _hadWeld = rd._countdownGateWeld ~= nil
					local _weldParent = rd._countdownGateWeld and rd._countdownGateWeld.Parent and rd._countdownGateWeld.Parent.Name or "nil"
					print(string.format("[MX-DEBUG] GREEN unweld userId=%d hadWeld=%s weldParent=%s primaryAnchored=%s", userId, tostring(_hadWeld), _weldParent, tostring(primary.Anchored)))
					local _gateSlotRelease = rd.GateSlot and race._gateSlotParts and race._gateSlotParts[rd.GateSlot]
					local _gateYRelease = _gateSlotRelease and _gateSlotRelease.Position.Y or -1
					local _primaryYBefore = primary.Position.Y
					if rd._countdownWelds then
						for _, _w in ipairs(rd._countdownWelds) do
							if _w and _w.Parent then _w:Destroy() end
						end
						rd._countdownWelds = nil
					end
					if rd._countdownGateWeld and rd._countdownGateWeld.Parent then
						rd._countdownGateWeld:Destroy()
					end
					if rd._countdownAnchorMap then
						SetBikeAnchored(rd._bikeModel, false, rd._countdownAnchorMap)
						rd._countdownAnchorMap = nil
					elseif primary.Anchored then
						primary.Anchored = false
					end
					rd._countdownGateWeld = nil
					rd._countdownAnchored = nil
					-- No velocity stomp between unweld and ownership handoff: zeroing
					-- velocity after release erased the rider's launch and made the
					-- authority swap visibly snap the bike at gate drop.
					local owner = Players:GetPlayerByUserId(userId)
					if owner then pcall(function() primary:SetNetworkOwner(owner) end) end
					local _net = nil
					pcall(function() _net = primary:GetNetworkOwner() end)
					print(string.format("[MX-DEBUG] GREEN owner userId=%d resolved=%s netOwnerAfter=%s", userId, tostring(owner ~= nil), _net and _net.Name or "nil(server)"))
					do
						local _bikeRef = rd._bikeModel
						local _primaryRef = primary
						local _userIdRef = userId
						local _primaryYRef = _primaryYBefore
						local _gateYRef = _gateYRelease
						task.delay(0.1, function()
							if not (_bikeRef and _bikeRef.Parent and _primaryRef and _primaryRef.Parent) then return end
							local _fRef = _bikeRef:FindFirstChild("FrontSection")
							local _rRef = _bikeRef:FindFirstChild("RearSection")
							local _fW = _fRef and _fRef:FindFirstChild("Wheel")
							local _rW = _rRef and _rRef:FindFirstChild("Wheel")
							local _params = RaycastParams.new()
							_params.FilterDescendantsInstances = { _bikeRef }
							_params.FilterType = Enum.RaycastFilterType.Exclude
							local function _gap(part)
								if not part then return -1 end
								local origin = part.Position
								local radius = part.Size.Y * 0.5
								local res = workspace:Raycast(origin, Vector3.new(0, -20, 0), _params)
								if not res then return -1 end
								return (origin.Y - radius) - res.Position.Y
							end
							print(string.format("[MX-DEBUG] post-release userId=%d primaryY=%.2f gateY=%.2f drop=%.2f frontGap=%.2f rearGap=%.2f",
								_userIdRef, _primaryRef.Position.Y, _gateYRef, _primaryYRef - _primaryRef.Position.Y, _gap(_fW), _gap(_rW)))
							local _bal2 = _bikeRef:FindFirstChild("bal", true)
							local _lg2 = _bal2 and _bal2:FindFirstChild("LeanGyro")
							local _trip2 = _bikeRef:FindFirstChild("TripleTreeHinge", true)
							local _sg2 = _trip2 and _trip2:FindFirstChild("SteeringGyro")
							local _rA2 = _bikeRef:FindFirstChild("RearSection") and _bikeRef.RearSection:FindFirstChild("Axle")
							local _rh2 = _rA2 and _rA2:FindFirstChild("HingeConstraint")
							print(string.format("[MX-DEBUG] gyro-state userId=%d phase=post-release leanMaxTorque=%s steerMaxTorque=%s motorMaxTorque=%s",
								_userIdRef,
								_lg2 and tostring(_lg2.MaxTorque) or "nil",
								_sg2 and tostring(_sg2.MaxTorque) or "nil",
								_rh2 and tostring(_rh2.MotorMaxTorque) or "nil"))
							local _p = Players:GetPlayerByUserId(_userIdRef)
							local _h = _p and _p.Character and _p.Character:FindFirstChildOfClass("Humanoid")
							local _sp = _h and _h.SeatPart
							local _iface = _p and _p.PlayerGui and _p.PlayerGui:FindFirstChild("Interface")
							print(string.format("[MX-DEBUG] post-release-motor userId=%d motorMaxTorque=%s humanoidSeat=%s interfaceGui=%s",
								_userIdRef,
								_rh2 and tostring(_rh2.MotorMaxTorque) or "nil",
								_sp and _sp.Name or "nil",
								_iface and "PRESENT" or "ABSENT"))
						end)
					end
				end
				if rd._aerialAlign then
					local alignRef, attachRef = rd._aerialAlign, rd._aerialAttachment
					rd._aerialAlign = nil
					rd._aerialAttachment = nil
					task.delay(0.1, function()
						if alignRef  and alignRef.Parent  then alignRef:Destroy() end
						if attachRef and attachRef.Parent then attachRef:Destroy() end
					end)
				end
			else
				if rd._countdownWelds then
					for _, _w in ipairs(rd._countdownWelds) do
						if _w and _w.Parent then _w:Destroy() end
					end
					rd._countdownWelds = nil
				end
				if rd._countdownGateWeld and rd._countdownGateWeld.Parent then rd._countdownGateWeld:Destroy() end
				rd._countdownGateWeld = nil
				rd._countdownAnchored = nil
				rd._countdownAnchorMap = nil
			end
		end

		if race._destroyed or race.Phase ~= PHASE_COUNTDOWN then return end
		DestroyAllHighlights(race)
		DropGates(race)
		-- Gate is dropped: hand the click detector back to players.
		SetGateRaceActive(race, false)
		BeginRacing(race)
		task.delay(7, function()
			if not race._destroyed then ResetGates(race) end
		end)
	end)
end

SetGateRaceActive = function(race, active)
	local gateModel = race._gateModel
	if not gateModel then return end
	gateModel:SetAttribute("RaceActive", active and true or false)
	local _door = gateModel:FindFirstChild("DoorFrame", true)
	if _door and _door:IsA("BasePart") then
		_door.Anchored = true
	end
	print("[MX-DEBUG] Set RaceActive=" .. tostring(active) .. " on gate", gateModel.Name)
end

DropGates = function(race)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end
	BroadcastToAll(race, GateDropped, { RaceId = race.RaceId, TrackId = race.TrackId })

	local dropDuration = RaceConfig.GATE.DROP_DURATION or 0.3
	local unanchorList = {}
	print("[MX-DEBUG] DropGates: skipping re-anchor (bikes already settled post-GREEN)")

	local function UnanchorAll()
		for _, entry in ipairs(unanchorList) do
			local primary, wasAnchored = entry[1], entry[2]
			if primary and primary.Parent then primary.Anchored = wasAnchored end
		end
		if #unanchorList > 0 then
			print(string.format("[MX-DEBUG] Unanchored %d bikes after gate-drop animation", #unanchorList))
		end
	end

	local gateModel = race._gateModel
	if not gateModel then
		print("[MX-DEBUG] No gate model configured for track", race.TrackId, "— skipping gate drop animation")
		UnanchorAll()
		return
	end

	local trigger = nil
	for attempt = 1, 3 do
		trigger = gateModel:FindFirstChild("RaceTrigger", true)
		if trigger and trigger:IsA("BindableEvent") then break end
		print("[MX-DEBUG] RaceTrigger not found on attempt", attempt, "— retrying")
		task.wait(0.1)
	end

	if not trigger or not trigger:IsA("BindableEvent") then
		warn("[RaceServer] Gate model '" .. gateModel.Name
			.. "' has no RaceTrigger BindableEvent — cannot drop after 3 attempts")
		UnanchorAll()
		return
	end

	for _uid, _rd in pairs(race.Racers) do _GATEDBG("gate-drop", race, _rd.GateSlot) end
	print("[MX-DEBUG] Firing gate drop for race", race.RaceId)
	race._gateDropped = true
	trigger:Fire("DROP")

	task.delay(0.05, UnanchorAll)
end

ResetGates = function(race)
	-- RaceActive intentionally stays true here: the door must remain
	-- click-locked for the whole race. CleanupRace clears it.

	if race._gateSlotHomes then
		for _i, _home in pairs(race._gateSlotHomes) do
			local _slot = race._gateSlotParts and race._gateSlotParts[_i]
			if _slot and _slot.Parent and _home and (_slot.CFrame.Position - _home.Position).Magnitude > 0.01 then
				_slot.CFrame = _home
			end
		end
	end

	if not race._gateDropped then return end
	local gateModel = race._gateModel
	if not gateModel then return end

	local trigger = gateModel:FindFirstChild("RaceTrigger", true)
	if trigger and trigger:IsA("BindableEvent") then
		print("[MX-DEBUG] Resetting gate for race", race.RaceId)
		trigger:Fire("RESET")
	end
	race._gateDropped = false
end

BeginRacing = function(race)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end
	race.RaceStartTick = tick()
	SetPhase(race, PHASE_RACING)

	-- Stall watchdog: without it a single AFK racer keeps the race in RACING
	-- forever (grace timer only starts on the first finish), holding an
	-- ActiveRaces slot and blocking the server auto-race.
	task.spawn(function()
		local timeout = RaceConfig.TIMING.RACING_STALL_TIMEOUT or 300
		local lastProgress = os.clock()
		local lastSnapshot = ""
		while not race._destroyed and race.Phase ~= PHASE_FINISHED do
			task.wait(15)
			if race._destroyed or race.Phase == PHASE_FINISHED then return end
			if race.IsPaused then
				lastProgress = os.clock()
				continue
			end
			local snap = {}
			for uid, rd in pairs(race.Racers) do
				if not rd.Finished and not rd.DNF then
					snap[#snap + 1] = uid .. ":" .. rd.CurrentLap .. ":" .. rd.CurrentCheckpoint
				end
			end
			table.sort(snap)
			local snapshot = table.concat(snap, ",")
			if snapshot ~= lastSnapshot then
				lastSnapshot = snapshot
				lastProgress = os.clock()
			elseif os.clock() - lastProgress > timeout then
				warn(string.format("[RaceServer] Stall watchdog: no checkpoint progress in %ds — ending race %s", timeout, race.RaceId))
				for uid, rd in pairs(race.Racers) do
					if not rd.Finished and not rd.DNF then
						local p = GetPlayerById(uid)
						if p then TriggerDNF(race, p, RaceConfig.DNF_REASON.TIMEOUT) end
					end
				end
				if not race._destroyed and race.Phase ~= PHASE_FINISHED then EndRace(race) end
				return
			end
		end
	end)

	for _, rd in pairs(race.Racers) do
		if not rd.DNF then
			rd.CurrentLap = 0
			-- Mid-loop finish (FinishLineAfter): the gate feeds the loop partway
			-- through the rotated order; lap 1 starts expecting the old CP1 and
			-- skips the checkpoints between the finish and the gate merge.
			rd.CurrentCheckpoint = race._lapEntryOffset or 0
			rd.CheckpointsHit = {}
			rd.LapStartTick = tick()
		end
	end

	UnlockRacers(race)
	ConnectCheckpoints(race)
	StartVehicleAudit(race)
	SetVisibilityGroups(race, true)

	print(string.format("[RaceServer] Race STARTED: %s | %d racers | Track: %s | Laps: %d",
		race.RaceId, race._racerCount, race.TrackName, race.LapCount))
end

EndRace = function(race)
	if race._destroyed or race.Phase == PHASE_FINISHED then return end

	SetPhase(race, PHASE_FINISHED)
	-- FORCE_END can arrive during COUNTDOWN or while paused: release everyone
	-- now instead of leaving them frozen/welded for the results window.
	race.IsPaused = false
	race._pausedPhase = nil
	UnlockRacers(race)
	for _, rd in pairs(race.Racers) do
		rd._weldInFlight = nil
		if rd._countdownWelds then
			for _, _w in ipairs(rd._countdownWelds) do
				if _w and _w.Parent then _w:Destroy() end
			end
			rd._countdownWelds = nil
		end
		if rd._countdownGateWeld then rd._countdownGateWeld:Destroy(); rd._countdownGateWeld = nil end
		if rd._countdownAnchorMap and rd._bikeModel and rd._bikeModel.Parent then
			SetBikeAnchored(rd._bikeModel, false, rd._countdownAnchorMap)
			rd._countdownAnchorMap = nil
		elseif rd._countdownAnchored and rd._bikeModel and rd._bikeModel.PrimaryPart then
			rd._bikeModel.PrimaryPart.Anchored = false
		end
		rd._countdownAnchored = nil
	end
	StopPositionUpdates(race)
	StopVehicleAudit(race)
	DisconnectCheckpoints(race)
	StopFalseStartMonitor(race)
	DestroyAllHighlights(race)

	local rawResults = GenerateResults(race)
	local finalResults = RaceUtil.ApplyPenalties(rawResults)

	local fastestLapInfo = nil
	if race.FastestLap.UserId then
		local fl = GetPlayerById(race.FastestLap.UserId)
		fastestLapInfo = {
			PlayerName = fl and fl.Name or "Unknown",
			Time = RaceUtil.FormatTime(race.FastestLap.Time),
			Lap = race.FastestLap.Lap,
			IsTrackRecord = false,
		}
		if race.FastestLap.Time < math.huge then
			pcall(function()
				local store = DataStoreService:GetOrderedDataStore(
					RaceConfig.GetBestLapLeaderboardKey(race.TrackId))
				local top = store:GetSortedAsync(true, 1):GetCurrentPage()
				local globalBest = top and #top > 0 and (top[1].value / 1000) or nil
				if not globalBest or race.FastestLap.Time < globalBest then
					fastestLapInfo.IsTrackRecord = true
				end
			end)
		end
	end

	local clientResults = {}
	for _, r in ipairs(finalResults) do
		clientResults[#clientResults + 1] = {
			PlayerName = r.PlayerName, UserId = r.UserId,
			Position = r.FinalPosition, OriginalPosition = r.Position,
			TotalTime = r.TotalRaceTime and RaceUtil.FormatTime(r.TotalRaceTime) or (r.DNF and "DNF" or "—"),
			BestLap = (r.BestLapTime and r.BestLapTime < math.huge) and RaceUtil.FormatTime(r.BestLapTime) or "—",
			Laps = r.CurrentLap or 0, DNF = r.DNF or false, DNFReason = r.DNFReason,
			-- "Cuts" means cuts, not skipped panels -- it must match what the
			-- position penalty is now calculated from.
			Cuts = r.CutCount or 0, PositionPenalty = r.PositionPenalty or 0,
			FalseStart = r.FalseStart or false,
			Placeholder = r.Placeholder or false,
		}
	end

	BroadcastToAll(race, RaceFinishedEvent, {
		RaceId = race.RaceId, TrackName = race.TrackName, Laps = race.LapCount,
		Results = clientResults, FastestLap = fastestLapInfo,
	})

	if RaceAdminModule then
		local webhookResults = {}
		for _, r in ipairs(finalResults) do
			if not r.Placeholder then webhookResults[#webhookResults + 1] = r end
		end
		RaceAdminModule.SendWebhookRaceFinished(race, webhookResults, race.FastestLap)
	end

	task.spawn(SaveRaceStats, race, finalResults)

	for userId in pairs(race.Spectators) do
		local p = GetPlayerById(userId)
		if p then
			SpectateUpdate:FireClient(p, { RaceId = race.RaceId, Event = "FORCE_EXIT_SPECTATE" })
		end
	end

	task.delay(RaceConfig.TIMING.RESULTS_DISPLAY_DURATION, function() CleanupRace(race) end)

	print(string.format("[RaceServer] Race FINISHED: %s | Finishers: %d | DNFs: %d",
		race.RaceId, #race.FinishOrder, #race.DNFList))
end

GenerateResults = function(race)
	local results = {}

	for _, userId in ipairs(race.FinishOrder) do
		local rd = race.Racers[userId]
		local snap = race.FinisherData and race.FinisherData[userId]
		if not rd and not snap then continue end
		local p = GetPlayerById(userId)
		local src = rd or snap
		local playerName = (p and p.Name) or (snap and snap.PlayerName) or "Unknown"
		results[#results + 1] = {
			PlayerName = playerName, UserId = userId,
			Position = src.FinishPosition, TotalRaceTime = src.TotalRaceTime,
			BestLapTime = src.BestLapTime, LapTimes = src.LapTimes,
			CurrentLap = src.CurrentLap, MissedCheckpoints = src.MissedCheckpoints,
			CutCount = src.CutCount, FalseStart = src.FalseStart, DNF = false,
			Bike = src.SelectedBikeName,
		}
	end

	for userId, rd in pairs(race.Racers) do
		if rd.DNF then
			local p = GetPlayerById(userId)
			results[#results + 1] = {
				PlayerName = p and p.Name or "Unknown", UserId = userId,
				Position = 999, TotalRaceTime = rd.TotalRaceTime,
				BestLapTime = rd.BestLapTime, LapTimes = rd.LapTimes,
				CurrentLap = rd.CurrentLap, MissedCheckpoints = rd.MissedCheckpoints,
				CutCount = rd.CutCount, FalseStart = rd.FalseStart,
				DNF = true, DNFReason = rd.DNFReason,
				Bike = rd.SelectedBikeName,
			}
		end
	end

	-- Racers who left mid-race still get a DNF result row (and a stat update
	-- in SaveRaceStats if they are still on the server).
	for userId, left in pairs(race.LeftRacerData or {}) do
		results[#results + 1] = {
			PlayerName = left.Name or "Unknown", UserId = userId,
			Position = 999, TotalRaceTime = left.TotalRaceTime,
			BestLapTime = left.BestLapTime, LapTimes = left.LapTimes or {},
			CurrentLap = left.Lap or 0, MissedCheckpoints = left.MissedCheckpoints or 0,
			CutCount = left.CutCount or 0, FalseStart = left.FalseStart or false,
			DNF = true, DNFReason = left.DNFReason or "Left race",
			Bike = left.SelectedBikeName,
		}
	end

	local _finished = {}
	for _, uid in ipairs(race.FinishOrder) do _finished[uid] = true end
	for userId, rd in pairs(race.Racers) do
		if not rd.DNF and not _finished[userId] then
			local p = GetPlayerById(userId)
			results[#results + 1] = {
				PlayerName = p and p.Name or "Unknown", UserId = userId,
				Position = 998, TotalRaceTime = nil,
				BestLapTime = rd.BestLapTime, LapTimes = rd.LapTimes,
				CurrentLap = rd.CurrentLap, MissedCheckpoints = rd.MissedCheckpoints,
				CutCount = rd.CutCount, FalseStart = rd.FalseStart,
				DNF = false, DNFReason = "Race ended by admin",
				Placeholder = true,
			}
		end
	end

	return results
end

SaveRaceStats = function(race, finalResults)
	if not RaceDataStoreModule then
		print("[MX-DEBUG] SaveRaceStats skipped — RaceDataStore not loaded")
		return
	end

	local _savable = 0
	for _, r in ipairs(finalResults) do if not r.Placeholder then _savable += 1 end end
	print("[MX-DEBUG] Saving stats for", _savable, "racers")
	for _, r in ipairs(finalResults) do
		if r.Placeholder then continue end
		local p = GetPlayerById(r.UserId)
		if p then
			pcall(function()
				RaceDataStoreModule.UpdateAfterRace(p, {
					TrackId = race.TrackId, FinalPosition = r.FinalPosition,
					TotalTime = r.TotalRaceTime, BestLap = r.BestLapTime,
					LapTimes = r.LapTimes, LapsCompleted = r.CurrentLap,
					DNF = r.DNF, Cuts = r.CutCount, FieldSize = _savable,
					Bike = r.Bike,
				})
			end)
		end
	end
end

CleanupRace = function(race)
	if race._destroyed then return end
	race._destroyed = true
	print("[MX-DEBUG] Cleaning up race", race.RaceId)

	StopPositionUpdates(race)
	StopVehicleAudit(race)
	DisconnectCheckpoints(race)
	SetVisibilityGroups(race, false)
	for _uid, _rd in pairs(race.Racers) do _GATEDBG("cleanup", race, _rd.GateSlot) end
	ResetGates(race)
	StopFalseStartMonitor(race)
	DestroyAllHighlights(race)

	for userId in pairs(race.Racers) do
		local rd = race.Racers[userId]
		if rd.Finished or rd.DNF then
			local _p = GetPlayerById(userId)
			if _p and _p.Character then
				RestorePlayerControl(_p)
				TeleportToExitSpawn(_p, race)
				ClearBikeGuis(_p)
			end
			if rd._charAddedConn then rd._charAddedConn:Disconnect(); rd._charAddedConn = nil end
			DestroyRaceBike(rd)
			PlayerRaceMap[userId] = nil
			continue
		end
		local p = GetPlayerById(userId)
		if p and p.Character then
			RestorePlayerControl(p)
			TeleportToExitSpawn(p, race)
			if race._debugCancelRestore then
				local h = p.Character:FindFirstChildOfClass("Humanoid")
				print(string.format("[CANCEL-DBG] post-restore uid=%d ws=%s sit=%s pstand=%s seat=%s",
					userId, h and tostring(h.WalkSpeed) or "noH", h and tostring(h.Sit) or "noH",
					h and tostring(h.PlatformStand) or "noH",
					(h and h.SeatPart and h.SeatPart:GetFullName()) or "nil"))
				if rd._bikeModel and rd._bikeModel.Parent then
					for _, _d in ipairs(rd._bikeModel:GetDescendants()) do
						if _d:IsA("BodyMover") or _d:IsA("AlignPosition") or _d:IsA("AlignOrientation") or _d:IsA("VehicleSeat") then
							print(string.format("[CANCEL-DBG] leftover-on-bike uid=%d %s(%s)", userId, _d.Name, _d.ClassName))
						end
					end
				else
					print(string.format("[CANCEL-DBG] bike-gone uid=%d", userId))
				end
				local _pRef, _uid = p, userId
				task.delay(0.5, function()
					local h2 = _pRef.Character and _pRef.Character:FindFirstChildOfClass("Humanoid")
					print(string.format("[CANCEL-DBG] +0.5s uid=%d ws=%s sit=%s seat=%s",
						_uid, h2 and tostring(h2.WalkSpeed) or "noH/respawn",
						h2 and tostring(h2.Sit) or "?",
						(h2 and h2.SeatPart and h2.SeatPart.Name) or "nil"))
				end)
			end
		end
		if rd._charAddedConn then rd._charAddedConn:Disconnect(); rd._charAddedConn = nil end
		DestroyRaceBike(rd)
		PlayerRaceMap[userId] = nil
	end

	for userId in pairs(race.Spectators) do
		PlayerSpectateMap[userId] = nil
		-- The race is removed from ActiveRaces before the client's STOP request
		-- can land, so clear streaming focus here or it stays parked on the dead
		-- race (StreamingEnabled: world streams around the wrong point).
		local _sp = GetPlayerById(userId)
		if _sp then pcall(function() _sp.ReplicationFocus = nil end) end
	end

	race.Racers, race.Spectators, race.GateSlots = {}, {}, {}
	race.FinishOrder, race.DNFList = {}, {}
	race.FinisherData = {}
	race.LeftRacerData = {}
	race._checkpointDebounce = {}
	race._racerCount = 0
	race._exitTeleporting = nil
	race._exitTeleported  = nil

	ActiveRaces[race.RaceId] = nil

	RaceStateUpdate:FireAllClients({ RaceId = race.RaceId, Event = "RACE_REMOVED" })
	RaceAnnounceClose:FireAllClients({ RaceId = race.RaceId })
	BroadcastRaceList()
	print("[RaceServer] Race cleaned up: " .. race.RaceId)

	if race.HostType == "server" then
		LastServerTrackId = race.TrackId
		task.delay(10, SpawnServerRace)
	elseif race.HostType == "player" and race.HostPlayerId then
		local hp = GetPlayerById(race.HostPlayerId)
		if hp then
			RaceStateUpdate:FireClient(hp, {
				Event = "HOST_RACE_ENDED",
				Reason = "Your race has ended. Open the Race Hub to host a new one!",
			})
		end
	end
end

local RACER_TAG       = "ProjectMX_Racer"
local RACER_GROUP     = "MX_Racers"
local FREEROAM_GROUP  = "MX_FreeRoam"
local SPECTATOR_GROUP = "MX_Spectators"

local function SetupCollisionGroups()
	for _, g in ipairs({ RACER_GROUP, FREEROAM_GROUP, SPECTATOR_GROUP, "RaceCars", "Players Anti-Collide" }) do
		pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, g)
	end

	-- MX groups: no self-collision (bikes/players within the same group must not collide)
	PhysicsService:CollisionGroupSetCollidable(RACER_GROUP,     RACER_GROUP,     false)
	PhysicsService:CollisionGroupSetCollidable(FREEROAM_GROUP,  FREEROAM_GROUP,  false)
	PhysicsService:CollisionGroupSetCollidable(SPECTATOR_GROUP, SPECTATOR_GROUP, false)

	-- MX groups: no cross-collision between different MX groups
	PhysicsService:CollisionGroupSetCollidable(RACER_GROUP,     FREEROAM_GROUP,  false)
	PhysicsService:CollisionGroupSetCollidable(RACER_GROUP,     SPECTATOR_GROUP, false)
	PhysicsService:CollisionGroupSetCollidable(FREEROAM_GROUP,  SPECTATOR_GROUP, false)

	-- MX groups must NOT collide with the legacy "RaceCars" group (free-roam bikes)
	-- or the "Players Anti-Collide" group (set immediately on spawn by Player Anti-Collide Handler).
	-- Without these rules, players in MX_FreeRoam collide with bikes in RaceCars.
	PhysicsService:CollisionGroupSetCollidable(RACER_GROUP,     "RaceCars",            false)
	PhysicsService:CollisionGroupSetCollidable(FREEROAM_GROUP,  "RaceCars",            false)
	PhysicsService:CollisionGroupSetCollidable(SPECTATOR_GROUP,  "RaceCars",            false)
	PhysicsService:CollisionGroupSetCollidable(RACER_GROUP,     "Players Anti-Collide", false)
	PhysicsService:CollisionGroupSetCollidable(FREEROAM_GROUP,  "Players Anti-Collide", false)
	PhysicsService:CollisionGroupSetCollidable(SPECTATOR_GROUP,  "Players Anti-Collide", false)

	-- Legacy groups: no self-collision and no cross-collision
	PhysicsService:CollisionGroupSetCollidable("RaceCars",            "RaceCars",            false)
	PhysicsService:CollisionGroupSetCollidable("Players Anti-Collide", "Players Anti-Collide", false)
	PhysicsService:CollisionGroupSetCollidable("RaceCars",            "Players Anti-Collide", false)
end

local function SetCharacterCollisionGroup(player, groupName)
	if not player or not player.Character then return end
	for _, part in ipairs(player.Character:GetDescendants()) do
		if part:IsA("BasePart") then
			pcall(function() part.CollisionGroup = groupName end)
		end
	end
end

local function ApplyCollisionGroupsToRace(race, racingActive)
	local rg = racingActive and RACER_GROUP or FREEROAM_GROUP
	local sg = racingActive and SPECTATOR_GROUP or FREEROAM_GROUP
	for userId in pairs(race.Racers) do
		local p = GetPlayerById(userId)
		if p then SetCharacterCollisionGroup(p, rg) end
		local rd = race.Racers[userId]
		if rd and rd._bikeModel and rd._bikeModel.Parent then
			for _, part in ipairs(rd._bikeModel:GetDescendants()) do
				if part:IsA("BasePart") then
					pcall(function() part.CollisionGroup = rg end)
				end
			end
		end
	end
	for userId in pairs(race.Spectators) do
		local p = GetPlayerById(userId)
		if p then SetCharacterCollisionGroup(p, sg) end
	end
end

local function BuildRacerIdPayload(race)
	local idMap   = {}
	local idArray = {}
	local bikeMap = {}
	for userId in pairs(race.Racers) do
		idMap[tostring(userId)] = true
		idArray[#idArray + 1]   = userId
		local rd = race.Racers[userId]
		if rd and rd._bikeModel and rd._bikeModel.Parent then
			bikeMap[tostring(userId)] = rd._bikeModel
		end
	end
	return idMap, idArray, bikeMap
end

SetVisibilityGroups = function(race, active)
	if not active then
		for userId in pairs(race.Racers) do
			local p = GetPlayerById(userId)
			if p and p.Character then CollectionService:RemoveTag(p.Character, RACER_TAG) end
		end
		ApplyCollisionGroupsToRace(race, false)
		VisibilityUpdate:FireAllClients({ RaceId = race.RaceId, Enabled = false })
		return
	end

	for userId in pairs(race.Racers) do
		local p = GetPlayerById(userId)
		if p and p.Character then CollectionService:AddTag(p.Character, RACER_TAG) end
	end

	ApplyCollisionGroupsToRace(race, true)

	local racerIdMap, racerIdArray, racerBikes = BuildRacerIdPayload(race)

	print("[MX-DEBUG] Broadcasting visibility for race", race.RaceId, "|",
		#racerIdArray, "racers |", table.concat(racerIdArray, ","))

	for userId in pairs(race.Racers) do
		local p = GetPlayerById(userId)
		if p then
			VisibilityUpdate:FireClient(p, {
				RaceId        = race.RaceId,
				Enabled       = true,
				RacerUserIds  = racerIdMap,
				RacerIdArray  = racerIdArray,
				RacerBikes    = racerBikes,
				IsRacer       = true,
				IsSpectator   = false,
				IsOutsider    = false,
			})
		end
	end

	for userId in pairs(race.Spectators) do
		local p = GetPlayerById(userId)
		if p then
			VisibilityUpdate:FireClient(p, {
				RaceId        = race.RaceId,
				Enabled       = true,
				RacerUserIds  = racerIdMap,
				RacerIdArray  = racerIdArray,
				RacerBikes    = racerBikes,
				IsRacer       = false,
				IsSpectator   = true,
				IsOutsider    = false,
			})
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if not race.Racers[p.UserId] and not race.Spectators[p.UserId] then
			VisibilityUpdate:FireClient(p, {
				RaceId        = race.RaceId,
				Enabled       = true,
				RacerUserIds  = racerIdMap,
				RacerIdArray  = racerIdArray,
				RacerBikes    = racerBikes,
				IsRacer       = false,
				IsSpectator   = false,
				IsOutsider    = true,
			})
		end
	end
end

local function HandlePlayerAdded(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)

		local raceId = PlayerRaceMap[player.UserId]
		local race = raceId and ActiveRaces[raceId] or nil

		if race and (race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD) then
			SetCharacterCollisionGroup(player, RACER_GROUP)
		elseif PlayerSpectateMap[player.UserId] then
			SetCharacterCollisionGroup(player, SPECTATOR_GROUP)
		else
			SetCharacterCollisionGroup(player, FREEROAM_GROUP)
		end

		if not race then return end

		if race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD then
			local rd = race.Racers[player.UserId]
			if rd and not rd.Finished and not rd.DNF then
				local respawnCfg = RaceConfig.RESPAWN or {}
				rd._respawnCount = (rd._respawnCount or 0) + 1
				local maxRespawns = respawnCfg.MAX_RESPAWNS_PER_RACE or 3

				if maxRespawns > 0 and rd._respawnCount > maxRespawns then
					TriggerDNF(race, player, string.format("Exceeded respawn limit (%d/%d)",
						rd._respawnCount - 1, maxRespawns))
				else
					warn(string.format("[RaceServer] %s respawned mid-race (%d/%d) — rolling back to last CP",
						player.Name, rd._respawnCount, maxRespawns))

					if respawnCfg.ROLLBACK_TO_LAST_CP ~= false then
						local lastCpIndex = rd.CurrentCheckpoint
						if lastCpIndex == 0 and rd.CurrentLap > 0 then
							lastCpIndex = #(race._checkpointParts or {})
						end
						-- Was: CFrame.new(checkpointCentroid + (0, 5, 0)) with no
						-- raycast, i.e. the rider was dropped ~25 studs above the
						-- panel's midpoint and fell wherever gravity took them.
						-- Same solver as retry now: ground-snapped and facing forward.
						local rollbackCF = lastCpIndex > 0
							and ResolveCheckpointSpawn(race, lastCpIndex, { player.Character })
							or nil
						if rollbackCF then
							local yOffset = respawnCfg.ROLLBACK_Y_OFFSET or 5
							local newHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
							if newHrp then
								newHrp.CFrame = rollbackCF + Vector3.new(0, yOffset, 0)
							end
						end
					end

					rd._respawnGraceUntil = tick() + (respawnCfg.GRACE_WINDOW_SEC or 5)
					rd._lastAuditPos = nil

					RaceStateUpdate:FireClient(player, {
						RaceId = race.RaceId, Event = "RESPAWN_ROLLBACK",
						RespawnCount = rd._respawnCount, MaxRespawns = maxRespawns,
						GraceSeconds = respawnCfg.GRACE_WINDOW_SEC or 5,
					})
				end
			end
		end

		task.wait(0.3)
		if race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD then
			SetVisibilityGroups(race, true)
		end

		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Seated:Connect(function(active, seat)
				local raceId2 = PlayerRaceMap[player.UserId]
				if not raceId2 then return end
				local race2 = ActiveRaces[raceId2]
				if not race2 then return end
				local rd2 = race2.Racers[player.UserId]

				if active and seat and rd2 then
					local bikeModel = seat:FindFirstAncestorOfClass("Model")
					if bikeModel and bikeModel ~= player.Character then
						rd2._bikeModel = bikeModel
						rd2._bikeSeat  = seat
						print(string.format("[MX-DEBUG] Cached bike %s for %s on mount",
							bikeModel.Name, player.Name))

						if race2.Phase == PHASE_COUNTDOWN and race2._countdownBikeAnchors then
							if WeldOneBikeToGate(race2, rd2, player.UserId) then
								print(string.format("[MX-DEBUG] Late-mount anchor for %s during countdown", player.Name))
							end
						end

						if race2.Phase == PHASE_RACING or race2.Phase == PHASE_GRACE_PERIOD then
							for _, part in ipairs(bikeModel:GetDescendants()) do
								if part:IsA("BasePart") then
									pcall(function() part.CollisionGroup = RACER_GROUP end)
								end
							end
						end
					end
				end

				-- Pre-green dismount (mobile Exit button at/before gate drop):
				-- unseating breaks the gate weld + chassis; force re-seat until
				-- the gates actually drop.
				if not active and rd2
					and (race2.Phase == PHASE_GATE_PICK or race2.Phase == PHASE_COUNTDOWN)
					and not race2._greenReleased then
					task.delay(0.4, function()
						if race2._destroyed or race2._greenReleased then return end
						if race2.Phase ~= PHASE_GATE_PICK and race2.Phase ~= PHASE_COUNTDOWN then return end
						if not race2.Racers[player.UserId] then return end
						local seat2 = rd2._bikeSeat
						local h2 = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
						if seat2 and seat2.Parent and h2 and seat2.Occupant == nil then
							SeatPlayerClean(player, seat2, h2)
							print(string.format("[MX-DEBUG] Re-seated %s after pre-green dismount", player.Name))
						end
					end)
				end

				if race2.Phase ~= PHASE_RACING and race2.Phase ~= PHASE_GRACE_PERIOD then return end
				if not active then
					print(string.format("[MX-DEBUG] %s dismounted during racing", player.Name))
					if player.Character then
						pcall(function()
							CollectionService:AddTag(player.Character, "ProjectMX_Racer")
							for _, part in ipairs(player.Character:GetDescendants()) do
								if part:IsA("BasePart") then part.CollisionGroup = "MX_Racers" end
							end
						end)
					end
					RaceStateUpdate:FireClient(player, {
						RaceId = race2.RaceId, Event = "DISMOUNTED_MID_RACE",
						Message = "You're off your bike — remount or you'll be DNF'd",
					})
				end
			end)
		end
	end)
end

for _, p in ipairs(Players:GetPlayers()) do HandlePlayerAdded(p) end
Players.PlayerAdded:Connect(HandlePlayerAdded)
SetupCollisionGroups()

JoinRaceEvent.OnServerEvent:Connect(function(player, data)
	if not RateLimit(player, "JoinRace") then return end
	if not data or not data.RaceId then return end

	local race = ActiveRaces[data.RaceId]
	if not race then
		RaceStateUpdate:FireClient(player, { Event = "JOIN_FAILED", Reason = "Race not found" })
		return
	end

	if race.Password and data.Password ~= race.Password and player.UserId ~= race.HostPlayerId then
		RaceStateUpdate:FireClient(player, { Event = "JOIN_FAILED", Reason = "Incorrect password" })
		return
	end

	if data.Action == "SPECTATE" then
		local added = AddSpectator(race, player)
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = added and "SPECTATE_STARTED" or "SPECTATE_FAILED",
		})
		return
	end

	local bikeName = data.BikeName
	if bikeName then
		local vehicles = ServerStorage:FindFirstChild("Vehicles")
		local template = vehicles and vehicles:FindFirstChild(bikeName)
		if not template then
			RaceStateUpdate:FireClient(player, { Event = "JOIN_FAILED", Reason = "Bike not found: " .. bikeName })
			return
		end
		if template:GetAttribute("Blocked") then
			RaceStateUpdate:FireClient(player, { Event = "JOIN_FAILED", Reason = "Bike is banned" })
			return
		end
	end

	if race.Phase == PHASE_INTERMISSION or race.Phase == PHASE_GATE_PICK then
		if PlayerRaceMap[player.UserId] == race.RaceId then
			if bikeName then
				local rd = race.Racers[player.UserId]
				if rd then
					local _ok, _why = IsBikeAllowedInRace(race, bikeName)
					if not _ok then
						RaceStateUpdate:FireClient(player, { RaceId = race.RaceId, Event = "GATE_FAILED", Reason = _why })
					else
						rd.SelectedBikeName = bikeName
						print(string.format("[RaceServer] %s updated bike to %s in %s", player.Name, bikeName, race.RaceId))
					end
				end
			end
			return
		end
		local ok, msg = AddRacer(race, player)
		if ok and bikeName then
			local rd = race.Racers[player.UserId]
			if rd and IsBikeAllowedInRace(race, bikeName) then rd.SelectedBikeName = bikeName end
		end
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = ok and "JOIN_SUCCESS" or "JOIN_FAILED",
			Reason = msg, LapCount = ok and race.LapCount or nil,
			HostPlayerId = ok and race.HostPlayerId or nil,
			HostType = ok and race.HostType or nil,
			BikeClass = ok and race.BikeClass or nil,
			MaxRacers = ok and race.MaxRacers or nil,
			RacerCount = ok and race._racerCount or nil,
			Password = (ok and player.UserId == race.HostPlayerId) and race.Password or nil,
		})
	else
		local added = AddSpectator(race, player)
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = added and "SPECTATE_STARTED" or "SPECTATE_FAILED",
		})
	end
end)

LeaveRaceEvent.OnServerEvent:Connect(function(player)
	if not RateLimit(player, "LeaveRace") then return end
	local raceId = PlayerRaceMap[player.UserId]
	if raceId then
		local race = ActiveRaces[raceId]
		if race then
			if race.HostPlayerId == player.UserId
				and race.Phase ~= PHASE_RACING and race.Phase ~= PHASE_GRACE_PERIOD then
				RestorePlayerControl(player)
				TeleportToExitSpawn(player, race)
				CancelRace(race, "Host left", true)
				return
			end
			RestorePlayerControl(player)
			TeleportToExitSpawn(player, race)
			RemoveRacer(race, player, "Left race")
		end
		return
	end

	local spectateId = PlayerSpectateMap[player.UserId]
	if spectateId then
		local race = ActiveRaces[spectateId]
		if race then
			TeleportToExitSpawn(player, race)
			RemoveSpectator(race, player)
		end
	end
end)

SelectGateEvent.OnServerEvent:Connect(function(player, data)
	if not RateLimit(player, "SelectGate") then return end
	if not data or not data.RaceId or not data.Slot then return end
	if type(data.Slot) ~= "number" or data.Slot ~= math.floor(data.Slot) or data.Slot < 1 then return end
	local race = ActiveRaces[data.RaceId]
	if not race then return end
	race._lastActivity = os.clock()

	local ok, msg = SelectGateSlot(race, player, data.Slot)
	if not ok then
		RaceStateUpdate:FireClient(player, {
			RaceId = race.RaceId, Event = "GATE_FAILED",
			Slot = data.Slot, Reason = msg,
		})
	end
end)

RetryRaceEvent.OnServerEvent:Connect(function(player)
	if not RateLimit(player, "RetryRace") then return end
	local raceId = PlayerRaceMap[player.UserId]
	if not raceId then return end
	local race = ActiveRaces[raceId]
	if not race then return end

	local ok, msg = HandleRetry(race, player)
	if not ok then
		print("[MX-DEBUG] Retry rejected for", player.Name, ":", msg)
	end
end)

HostCommand.OnServerEvent:Connect(function(player, data)
	if not RateLimit(player, "HostCommand") then return end
	if not data or not data.RaceId or not data.Command then return end
	local race = ActiveRaces[data.RaceId]
	if not race or race._destroyed then
		-- The button must never feel dead: reset the host's stale lobby UI
		-- and tell them what happened.
		RaceStateUpdate:FireClient(player, { Event = "RACE_REMOVED", RaceId = data.RaceId })
		RaceStateUpdate:FireClient(player, {
			Event = "JOIN_FAILED", Reason = "That race no longer exists — please host again",
		})
		return
	end
	if race.HostPlayerId ~= player.UserId then return end
	race._lastActivity = os.clock()

	if data.Command == "BEGIN_RACE" and race.Phase == PHASE_INTERMISSION then
		race._hostBeginSignaled = true
		print(string.format("[MX-DEBUG] Host %s → BEGIN_RACE on %s", player.Name, race.RaceId))
	elseif data.Command == "END_GATE_PICK" and race.Phase == PHASE_GATE_PICK then
		race._endGatePickSignaled = true
		print(string.format("[MX-DEBUG] Host %s → END_GATE_PICK on %s", player.Name, race.RaceId))
	elseif data.Command == "BEGIN_COUNTDOWN" then
		race._hostCountdownSignaled = true
		print(string.format("[MX-DEBUG] Host %s → BEGIN_COUNTDOWN on %s", player.Name, race.RaceId))
	end
end)

local function SetSpectatorFocus(specPlayer, targetPlayer)
	local _char = targetPlayer and targetPlayer.Character
	local _root = _char and (_char:FindFirstChild("HumanoidRootPart") or _char.PrimaryPart)
	specPlayer.ReplicationFocus = _root
end

SpectateRequest.OnServerEvent:Connect(function(player, data)
	if not RateLimit(player, "SpectateRequest") then return end
	if not data or not data.RaceId then return end
	local race = ActiveRaces[data.RaceId]
	if not race then return end

	if data.Action == "CYCLE" then
		if not (race.Spectators and race.Spectators[player.UserId]) then return end
		local racers = GetRacerPlayers(race)
		if #racers == 0 then
			SpectateUpdate:FireClient(player, { RaceId = race.RaceId, Event = "FORCE_EXIT_SPECTATE" })
			return
		end
		local nextIdx = 1
		for i, r in ipairs(racers) do
			if r.UserId == data.CurrentTarget then
				nextIdx = (i % #racers) + 1
				break
			end
		end
		local _tgt = racers[nextIdx]
		SetSpectatorFocus(player, _tgt)
		SpectateUpdate:FireClient(player, {
			RaceId = race.RaceId,
			TargetUserId = _tgt.UserId, TargetName = _tgt.Name,
		})

	elseif data.Action == "SELECT" and data.TargetUserId then
		if not (race.Spectators and race.Spectators[player.UserId]) then return end
		local target = GetPlayerById(data.TargetUserId)
		if target and race.Racers[target.UserId] then
			SetSpectatorFocus(player, target)
			SpectateUpdate:FireClient(player, {
				RaceId = race.RaceId, TargetUserId = target.UserId, TargetName = target.Name,
			})
		end

	elseif data.Action == "START" then
		AddSpectator(race, player)
		local racers = GetRacerPlayers(race)
		if #racers > 0 then
			SetSpectatorFocus(player, racers[1])
			SpectateUpdate:FireClient(player, {
				RaceId = race.RaceId, TargetUserId = racers[1].UserId, TargetName = racers[1].Name,
			})
		end

	elseif data.Action == "GET_RACERS" then
		local list = {}
		for _, r in ipairs(GetRacerPlayers(race)) do
			list[#list + 1] = { UserId = r.UserId, Name = r.Name }
		end
		SpectateUpdate:FireClient(player, { RaceId = race.RaceId, RacerList = list })

	elseif data.Action == "STOP" then
		player.ReplicationFocus = nil
		RemoveSpectator(race, player)
	end
end)

RequestRaceList.OnServerInvoke = function(player)
	if not RateLimit(player, "RequestRaceList") then return {} end
	local list = {}
	for _, race in pairs(ActiveRaces) do
		if not race._destroyed then list[#list + 1] = BuildRaceInfo(race) end
	end
	return list
end

RequestStats.OnServerInvoke = function(player)
	if not RateLimit(player, "RequestStats") then return RaceConfig.NewPlayerStats() end
	if RaceDataStoreModule then return RaceDataStoreModule.GetPlayerStats(player) end
	return RaceConfig.NewPlayerStats()
end

RequestGlobalLB.OnServerInvoke = function(player, data)
	if not RateLimit(player, "RequestGlobalLB") then return {} end
	if not RaceDataStoreModule then return {} end
	local clientCategory = data and data.Category or ""
	local datastoreKey = RaceConfig.ResolveLeaderboardKey(clientCategory)
	print("[MX-DEBUG] RequestGlobalLB:", clientCategory, "→ DS key:", datastoreKey)

	local ok, result = pcall(function() return RaceDataStoreModule.GetGlobalLeaderboard(datastoreKey) end)
	if not ok then
		warn("[RaceServer] GetGlobalLeaderboard failed:", result)
		return {}
	end
	return result or {}
end

RequestTrackRecords.OnServerInvoke = function(player, data)
	if not RateLimit(player, "RequestTrackRecords") then return {} end
	if not RaceDataStoreModule then return {} end
	if not data or not data.TrackId then return {} end
	local count = data.Count or 10
	print("[MX-DEBUG] RequestTrackRecords:", data.TrackId, "| count:", count)

	local ok, result = pcall(function()
		return RaceDataStoreModule.GetTrackRecords(data.TrackId, count)
	end)
	if not ok then
		warn("[RaceServer] GetTrackRecords failed:", result)
		return {}
	end
	return result or {}
end

RequestGateSlots.OnServerInvoke = function(player, data)
	if not RateLimit(player, "RequestGateSlots") then return {} end
	if not data or not data.RaceId then return {} end
	local race = ActiveRaces[data.RaceId]
	return race and PackGateSlots(race) or {}
end

RequestRaceState.OnServerInvoke = function(player, data)
	if not RateLimit(player, "RequestRaceState") then return nil end
	if not data or not data.RaceId then return nil end
	local race = ActiveRaces[data.RaceId]
	if not race or race._destroyed then return nil end
	return {
		RaceId = race.RaceId, Phase = race.Phase, Status = race.Status,
		TrackName = race.TrackName, LapCount = race.LapCount, MaxRacers = race.MaxRacers,
		RacerCount = race._racerCount, GateSlots = PackGateSlots(race), IsPaused = race.IsPaused,
	}
end

HasGamepassFunc.OnServerInvoke = function(player)
	if not RateLimit(player, "HasGamepass") then return false end
	return RaceUtil.IsHost(player)
end

GamepassPurchasedEvent.OnServerEvent:Connect(function(player)
	if not RateLimit(player, "GamepassPurchased") then return end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, RaceConfig.HOST_GAMEPASS_ID)
	end)
	RaceUtil.UpdateGamepassCache(player, ok and owns or false)
end)

RequestHostRace.OnServerInvoke = function(player, data)
	if not RateLimit(player, "RequestHostRace") then return false, "Rate-limited — try again shortly" end
	if not data then return false, "No data provided" end
	if not RaceUtil.IsHost(player) then return false, "You need the Host Gamepass to create races" end
	if PlayerRaceMap[player.UserId] then return false, "You are already in a race" end

	local ok, err = RaceUtil.ValidateRaceCreation(data, player)
	if not ok then return false, err end

	for _, r in pairs(ActiveRaces) do
		if r.HostPlayerId == player.UserId and not r._destroyed then
			return false, "You already have an active race"
		end
	end

	if RaceUtil.DictCount(ActiveRaces) >= RaceConfig.LIMITS.MAX_ACTIVE_RACES then
		return false, "The server has reached the maximum number of active races"
	end

	-- One race per track: gate slots are physical parts, so two races on the
	-- same track weld different fields onto the same gates (riders inside
	-- each other). Server races block hosting the track too.
	for _, r in pairs(ActiveRaces) do
		if not r._destroyed and r.TrackId == data.TrackId and r.Phase ~= PHASE_FINISHED then
			return false, "Track is in use by another race — pick a different track"
		end
	end

	local newRace = CreateRace("player", player.UserId, data.TrackId, {
		Laps = data.Laps, MaxRacers = data.MaxRacers,
		Password = data.Password, BikeClass = data.BikeClass,
	})
	if not newRace then return false, "Failed to create race" end

	if RaceDataStoreModule then task.spawn(RaceDataStoreModule.AwardHostBadge, player) end
	if RaceAdminModule then RaceAdminModule.SendWebhookRaceCreated(newRace) end

	StartIntermission(newRace)
	-- Honour AddRacer's result: a bike-class / blocked-bike mismatch used to
	-- be discarded, leaving the host outside their own race while the UI
	-- showed a lobby they weren't in (race then cancelled for 0 racers).
	local _added, _addErr = AddRacer(newRace, player)
	if _added == false then
		CleanupRace(newRace)
		return false, _addErr or "Could not join your own race"
	end
	-- Host goes straight to the staging area like every other joiner:
	-- being at the track pre-streams the gate region (bike physics) and
	-- lets the host see the lobby fill up.
	if newRace._stagingArea then
		TeleportToPart(player, newRace._stagingArea, 5)
	else
		warn(string.format("[RaceServer] No staging area for %s — host %s not teleported",
			tostring(newRace.TrackId), player.Name))
	end
	RaceStateUpdate:FireClient(player, {
		RaceId = newRace.RaceId, Event = "JOIN_SUCCESS",
		LapCount = newRace.LapCount,
		HostPlayerId = newRace.HostPlayerId,
		HostType = newRace.HostType,
		BikeClass = newRace.BikeClass,
		MaxRacers = newRace.MaxRacers,
		RacerCount = newRace._racerCount,
		Password = newRace.Password,
	})
	RaceStateUpdate:FireClient(player, {
		RaceId = newRace.RaceId, Event = "WAITING_FOR_HOST",
		HostPlayerId = newRace.HostPlayerId,
	})

	return true, newRace.RaceId
end

AdminCommand.OnServerEvent:Connect(function(player, data)
	if not RateLimit(player, "AdminCommand") then return end
	if not data or not data.Command then return end

	local command = data.Command
	local race = data.RaceId and ActiveRaces[data.RaceId] or nil

	if command == "GET_LOG" then
		if RaceAdminModule and RaceAdminModule.IsFullAdmin(player) then
			AdminLog:FireClient(player, RaceAdminModule.GetRecentLog(data.Count or 30))
		end
		return
	end

	local allowed, reason = RaceAdminModule.ValidateCommand(player, command, race)
	if not allowed then
		RaceAdminModule.LogCommand(player, command, data, "DENIED: " .. reason)
		RaceStateUpdate:FireClient(player, { Event = "ADMIN_DENIED", Reason = reason })
		return
	end
	RaceAdminModule.LogCommand(player, command, data, "OK")

	print("[MX-DEBUG] Admin command:", command, "by", player.Name, "on race:", data.RaceId or "none")

	if command == "FORCE_START" and race then
		if race.Phase == PHASE_INTERMISSION and race._racerCount >= 1 then
			-- FORCE START means "go now": skip the gate-pick window, the host
			-- BEGIN COUNTDOWN wait and the pitboard, so the race lands straight
			-- on RED -> 3 -> 2 -> 1 -> GREEN. Anyone without a gate is
			-- auto-assigned one (and has their bike spawned) by AutoAssignGates.
			race._forceStart = true
			race._hostBeginSignaled = true
			StartGateSelect(race)
		end

	elseif command == "FORCE_END" and race then
		EndRace(race)

	elseif command == "CANCEL_RACE" and race then
		CancelRace(race, "Cancelled by admin")

	elseif command == "FORCE_GATE_DROP" and race then
		if race.Phase == PHASE_COUNTDOWN then
			StopFalseStartMonitor(race)
			ValidateRacersAtGates(race)
			-- Same release sequence as the natural green light: without it the
			-- bikes stayed welded to the gates and racers stayed locked, which
			-- broke the race on force gate drop.
			race._greenReleased = true
			UnlockRacers(race)
			for userId, rd in pairs(race.Racers) do
				rd._weldInFlight = nil
				if rd._countdownWelds then
					for _, _w in ipairs(rd._countdownWelds) do
						if _w and _w.Parent then _w:Destroy() end
					end
					rd._countdownWelds = nil
				end
				if rd._countdownGateWeld then rd._countdownGateWeld:Destroy(); rd._countdownGateWeld = nil end
				if rd._bikeModel and rd._bikeModel.Parent then
					local primary = rd._bikeModel.PrimaryPart
					if primary and primary.Parent then
						if rd._countdownAnchorMap then
							SetBikeAnchored(rd._bikeModel, false, rd._countdownAnchorMap)
						elseif primary.Anchored then
							primary.Anchored = false
						end
						local owner = Players:GetPlayerByUserId(userId)
						if owner then pcall(function() primary:SetNetworkOwner(owner) end) end
					end
				end
				rd._countdownAnchorMap = nil
				rd._countdownAnchored = nil
				if rd._aerialAlign and rd._aerialAlign.Parent then rd._aerialAlign:Destroy() end
				if rd._aerialAttachment and rd._aerialAttachment.Parent then rd._aerialAttachment:Destroy() end
				rd._aerialAlign = nil
				rd._aerialAttachment = nil
			end
			DestroyAllHighlights(race)
			DropGates(race)
			SetGateRaceActive(race, false)
			BeginRacing(race)
			task.delay(7, function()
				if not race._destroyed then ResetGates(race) end
			end)
		end

	elseif command == "KICK_RACER" and race then
		local target = data.TargetUserId and GetPlayerById(data.TargetUserId)
		if target then
			TeleportToExitSpawn(target, race)
			if race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD then
				local _krd = race.Racers[target.UserId]
				if _krd then _krd._skipAutoSpectate = true end
				TriggerDNF(race, target, RaceConfig.DNF_REASON.KICKED)
			else
				RemoveRacer(race, target, "Kicked by admin")
			end
			RaceStateUpdate:FireClient(target, {
				Event = "KICKED_FROM_RACE", Reason = "Removed by an administrator",
			})
		end

	elseif command == "PAUSE" and race then
		if race.Phase == PHASE_RACING and not race.IsPaused then
			race._pausedPhase = race.Phase
			race._pauseStartTick = tick()
			race.IsPaused = true
			LockRacersOnGates(race)
			-- Freeze bikes too: walk-speed locks don't stop a rolling bike.
			race._pauseAnchored = {}
			for _, rd in pairs(race.Racers) do
				local _prim = rd._bikeModel and rd._bikeModel.PrimaryPart
				if _prim and not _prim.Anchored then
					race._pauseAnchored[#race._pauseAnchored + 1] = { rd._bikeModel, SetBikeAnchored(rd._bikeModel, true) }
				end
			end
			StopPositionUpdates(race)
			BroadcastToAll(race, RaceStateUpdate, { RaceId = race.RaceId, Event = "RACE_PAUSED" })
		end

	elseif command == "RESUME" and race then
		if race.IsPaused and race._pausedPhase then
			-- Shift every running clock forward by the paused duration so
			-- pause time counts against nobody's race/lap/speed-check timers.
			local _pausedFor = race._pauseStartTick and (tick() - race._pauseStartTick) or 0
			race._pauseStartTick = nil
			if _pausedFor > 0 then
				if race.RaceStartTick and race.RaceStartTick > 0 then
					race.RaceStartTick += _pausedFor
				end
				for _, rd in pairs(race.Racers) do
					if rd.LapStartTick and rd.LapStartTick > 0 then rd.LapStartTick += _pausedFor end
					if rd._lastCheckpointTick and rd._lastCheckpointTick > 0 then rd._lastCheckpointTick += _pausedFor end
				end
			end
			race.IsPaused = false
			race.Phase = race._pausedPhase
			race._pausedPhase = nil
			UnlockRacers(race)
			if race._pauseAnchored then
				for _, _entry in ipairs(race._pauseAnchored) do
					local _model, _map = _entry[1], _entry[2]
					if _model and _model.Parent then SetBikeAnchored(_model, false, _map) end
				end
				race._pauseAnchored = nil
			end
			StartPositionUpdates(race)
			BroadcastToAll(race, RaceStateUpdate, { RaceId = race.RaceId, Event = "RACE_RESUMED" })
		end

	elseif command == "RESTART" and race then
		BroadcastToAll(race, RaceStateUpdate, { RaceId = race.RaceId, Event = "RACE_RESTARTED" })
		CleanupRace(race)

	elseif command == "CHANGE_LAPS" and race then
		if race.Phase == PHASE_INTERMISSION and data.Value then
			local n = tonumber(data.Value)
			if n then
				race.LapCount = math.clamp(n, RaceConfig.LIMITS.MIN_LAPS,
					math.min(RaceConfig.LIMITS.MAX_LAPS, race._trackData.MaxLaps))
				BroadcastState(race)
			end
		end

	elseif command == "CHANGE_TRACK" and race then
		if race.Phase == PHASE_INTERMISSION and data.TrackId then
			local newTrack = TrackConfig.GetTrack(data.TrackId)
			if newTrack and newTrack.Enabled ~= false then
				-- One race per track applies to admin track changes too.
				for _, r in pairs(ActiveRaces) do
					if r ~= race and not r._destroyed and r.TrackId == newTrack.Id and r.Phase ~= PHASE_FINISHED then
						RaceStateUpdate:FireClient(player, { Event = "ADMIN_DENIED", Reason = "Track is in use by another race" })
						return
					end
				end
				race.TrackId = newTrack.Id
				race.TrackName = newTrack.DisplayName
				race._trackData = newTrack
				-- Same compaction as CreateRace: nil holes break ipairs/# downstream.
				do
					local raw = TrackConfig.ResolveCheckpoints(newTrack.Id)
					local compact = {}
					for i = 1, #newTrack.CheckpointNames do
						if raw[i] then compact[#compact + 1] = raw[i] end
					end
					race._checkpointParts = compact
				end
				race._gateSlotParts   = TrackConfig.ResolveGateSlots(newTrack.Id)
				-- Refresh gate homes: ResetGates would otherwise CFrame the new
				-- track's slots onto the OLD track's cached positions.
				if not _gateSlotHomeCache[newTrack.Id] then
					local _homes = {}
					for _i, _slot in ipairs(race._gateSlotParts) do
						if _slot then _homes[_i] = _slot.CFrame end
					end
					_gateSlotHomeCache[newTrack.Id] = _homes
				end
				race._gateSlotHomes = _gateSlotHomeCache[newTrack.Id]
				race._gateModel       = TrackConfig.ResolveGateModel(newTrack.Id)
				race._startLine       = TrackConfig.ResolveStartLine(newTrack.Id)
				race._stagingArea     = TrackConfig.ResolveStagingArea(newTrack.Id)
				race._exitSpawn       = TrackConfig.ResolveExitSpawn(newTrack.Id)
				race._checkpointPositions = {}
				for i, cp in ipairs(race._checkpointParts) do
					race._checkpointPositions[i] = cp.Position
				end
				-- Same finish-line wiring as CreateRace (rotation + lap-1 entry).
				race._finishLinePart = TrackConfig.ResolveFinishLine(newTrack.Id)
				race._lapEntryOffset = 0
				if race._finishLinePart then
					local parts = race._checkpointParts
					local afterName = newTrack.FinishLineAfter
					if afterName then
						local afterIdx = nil
						for i, part in ipairs(parts) do
							if part.Name == afterName then afterIdx = i break end
						end
						if afterIdx and afterIdx < #parts then
							local rotated = {}
							for i = afterIdx + 1, #parts do rotated[#rotated + 1] = parts[i] end
							for i = 1, afterIdx do rotated[#rotated + 1] = parts[i] end
							race._checkpointParts = rotated
							parts = rotated
							race._lapEntryOffset = #rotated - afterIdx
						end
					end
					parts[#parts + 1] = race._finishLinePart
					race._checkpointPositions = {}
					for i, part in ipairs(parts) do race._checkpointPositions[i] = part.Position end
				end
				race.MaxRacers = math.min(race.MaxRacers, newTrack.MaxRacers)
				race.LapCount = math.min(race.LapCount, newTrack.MaxLaps)
				race.GateSlots = {}
				for i = 1, #newTrack.GateSlotNames do race.GateSlots[i] = nil end
				NotifyAll(race)
			end
		end

	elseif command == "CHANGE_RACER_LIMIT" and race then
		if race.Phase == PHASE_INTERMISSION and data.Value then
			local n = tonumber(data.Value)
			if n then
				race.MaxRacers = math.clamp(n, RaceConfig.LIMITS.MIN_RACERS,
					math.min(RaceConfig.LIMITS.MAX_RACERS, race._trackData.MaxRacers))
				BroadcastState(race)
			end
		end

	elseif command == "CREATE_RACE" then
		local track = TrackConfig.GetTrack(data.TrackId)
		if not track then return end
		local newRace = CreateRace("server", nil, data.TrackId, {
			Laps = data.Laps or track.DefaultLaps, MaxRacers = data.MaxRacers or track.MaxRacers,
		})
		if newRace then
			StartIntermission(newRace)
			if RaceAdminModule then RaceAdminModule.SendWebhookRaceCreated(newRace) end
			-- Bring the creating admin to the track so they can see the lobby
			-- fill up (and pre-stream the gate area for their own join).
			if newRace._stagingArea then TeleportToPart(player, newRace._stagingArea, 5) end
		end

	elseif command == "TELEPORT_TO_CHECKPOINT" and race then
		local idx = data.CheckpointIndex
		if idx and race._checkpointParts[idx] then
			local _rd = race.Racers[player.UserId]
			if _rd then DetachCountdownGateWeld(_rd) end
			local _gcf = GroundedCheckpointCFrame(race, idx)
			if _gcf then
				TeleportToCFrame(player, _gcf)
			else
				TeleportToPart(player, race._checkpointParts[idx])
			end
		end
	end

	RaceStateUpdate:FireClient(player, { Event = "ADMIN_CONFIRMED", Command = command })
end)

Players.PlayerRemoving:Connect(function(player)
	local raceId = PlayerRaceMap[player.UserId]
	if raceId then
		local race = ActiveRaces[raceId]
		if race then
			local rd = race.Racers[player.UserId]
			if rd and not rd.Finished and not rd.DNF
				and (race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD) then
				TriggerDNF(race, player, RaceConfig.DNF_REASON.DISCONNECT)
				RemoveRacer(race, player, "Disconnected after DNF")
			else
				RemoveRacer(race, player, "Disconnected")
			end
		end
		PlayerRaceMap[player.UserId] = nil
	end

	local spectateId = PlayerSpectateMap[player.UserId]
	if spectateId then
		local race = ActiveRaces[spectateId]
		if race then RemoveSpectator(race, player) end
		PlayerSpectateMap[player.UserId] = nil
	end

	for _, race in pairs(ActiveRaces) do
		if race.HostPlayerId == player.UserId and not race._destroyed then
			if race.Phase ~= PHASE_RACING and race.Phase ~= PHASE_GRACE_PERIOD then
				BroadcastToAll(race, RaceStateUpdate, {
					RaceId = race.RaceId, Event = "HOST_DISCONNECTED",
				})
				CleanupRace(race)
			end
		end
	end

	RaceUtil.ClearGamepassCache(player)
end)

-- Up to LIMITS.MAX_SERVER_RACES server races run at once, round-robining
-- through the enabled tracks: when a race ends, CleanupRace ->
-- task.delay(10, SpawnServerRace) fills the free slot with the NEXT track in
-- rotation. The 30s loop below doubles as a self-heal sweep.
local _spawningServerRaces = false
local _serverTrackCursor = 0

SpawnServerRace = function()
	if _spawningServerRaces then return end
	_spawningServerRaces = true

	local tracks = TrackConfig.GetEnabledTracks()
	local maxServer = math.min(RaceConfig.LIMITS.MAX_SERVER_RACES or 3, #tracks)

	local activeByTrack = {}
	local activeCount = 0
	for _, race in pairs(ActiveRaces) do
		if not race._destroyed then
			-- Player-hosted races block their track too (one race per track);
			-- only server races count toward the server-race cap.
			activeByTrack[race.TrackId] = true
			if race.HostType == "server" then activeCount += 1 end
		end
	end

	local scanned = 0
	while activeCount < maxServer and scanned < #tracks do
		_serverTrackCursor = (_serverTrackCursor % #tracks) + 1
		scanned += 1
		local track = tracks[_serverTrackCursor]
		if track and not activeByTrack[track.Id] then
			print("[MX-DEBUG] Spawning server race on track:", track.DisplayName)
			local newRace = CreateRace("server", nil, track.Id, {
				Laps = track.DefaultLaps, MaxRacers = track.MaxRacers,
				-- Optional per-track class for server races: a supermoto track
				-- sets ServerRaceClass = "supermoto" in its TrackConfig entry.
				BikeClass = track.ServerRaceClass,
			})
			if newRace then
				activeByTrack[track.Id] = true
				activeCount += 1
				StartIntermission(newRace)
			end
			task.wait(1.5)
		end
	end

	_spawningServerRaces = false
end

StartAutoRaceLoop = function()
	task.spawn(function()
		task.wait(10)
		SpawnServerRace()
		while true do
			task.wait(30)
			SpawnServerRace()
		end
	end)
end

do
	local results = TrackConfig.ValidateAllTracks()
	local trackCount = 0
	local lines = {
		"\n============================================",
		"🏍️  Project MX Racing System v2.5",
		"    " .. os.date("%Y-%m-%d %H:%M:%S"),
		"============================================",
	}

	for trackId, r in pairs(results) do
		trackCount += 1
		lines[#lines + 1] = (r.Success and "✅ " or "⚠️ ") .. r.DisplayName .. " (" .. trackId .. ")"
		if not r.Success then
			for _, e in ipairs(r.Errors) do lines[#lines + 1] = "   └ " .. e end
		end
	end

	lines[#lines + 1] = "--------------------------------------------"
	lines[#lines + 1] = string.format(
		"Tracks: %d | MaxRaces: %d | Intermission: %ds | GatePick: %ds | Grace: %ds | Results: %ds | MaxCuts: %d",
		trackCount, RaceConfig.LIMITS.MAX_ACTIVE_RACES,
		RaceConfig.TIMING.INTERMISSION_DURATION, RaceConfig.TIMING.GATE_PICK_DURATION,
		RaceConfig.TIMING.GRACE_PERIOD_DURATION, RaceConfig.TIMING.RESULTS_DISPLAY_DURATION,
		RaceConfig.MAX_CUTS_BEFORE_DNF)
	lines[#lines + 1] = string.format(
		"Player spawn: %ds behind gate | Zone box: %dx%dx%d | Validation grace: %ds | Retry cd: %.1fs",
		PLAYER_SPAWN_OFFSET, ZONE_HIGHLIGHT_SIZE.X, ZONE_HIGHLIGHT_SIZE.Y, ZONE_HIGHLIGHT_SIZE.Z,
		VALIDATION_GRACE_SECONDS, RaceConfig.RETRY.COOLDOWN or 0.2)
	lines[#lines + 1] = string.format(
		"Anti-cheat: MaxSpd %d studs/s | MaxYDev %d | MinLap %ds | FwdHit %s",
		RaceConfig.ANTI_CHEAT.MAX_CHECKPOINT_SPEED,
		RaceConfig.ANTI_CHEAT.MAX_Y_DEVIATION,
		RaceConfig.ANTI_CHEAT.MIN_LAP_TIME,
		RaceConfig.ANTI_CHEAT.REQUIRE_FORWARD_HIT and "ON" or "off")
	lines[#lines + 1] = string.format(
		"RaceAdmin: %s | RaceDataStore: %s | Webhook: %s",
		RaceAdminModule and "✅ loaded" or "⚠️ not found",
		RaceDataStoreModule and "✅ loaded" or "⚠️ not found",
		RaceConfig.WEBHOOK.ENABLED and "ON" or "off")
	lines[#lines + 1] = "============================================"

	print(table.concat(lines, "\n"))
	StartAutoRaceLoop()
	print("✅ RaceServer v2.5 initialization complete!\n")
end

game:BindToClose(function()
	print("[RaceServer] BindToClose: flushing in-flight races")
	local flushedRacers = 0
	local touchedRaces  = 0

	for _, race in pairs(ActiveRaces) do
		if not race._destroyed and (race.Phase == PHASE_RACING or race.Phase == PHASE_GRACE_PERIOD) then
			touchedRaces += 1
			race._destroyed = true

			for _, rd in pairs(race.Racers) do
				if not rd.Finished and not rd.DNF then
					rd.DNF = true
					rd.DNFReason = "Server shutdown"
				end
			end

			local ok, rawResults = pcall(GenerateResults, race)
			if ok and rawResults then
				local finalResults = RaceUtil.ApplyPenalties(rawResults)
				local _fieldSize = 0
				for _, rr in ipairs(finalResults) do if not rr.Placeholder then _fieldSize += 1 end end
				for _, r in ipairs(finalResults) do
					local p = GetPlayerById(r.UserId)
					if p and RaceDataStoreModule then
						task.spawn(function()
							pcall(RaceDataStoreModule.UpdateAfterRace, p, {
								TrackId       = race.TrackId,
								FinalPosition = r.FinalPosition,
								TotalTime     = r.TotalRaceTime,
								BestLap       = r.BestLapTime,
								LapTimes      = r.LapTimes,
								LapsCompleted = r.CurrentLap,
								DNF           = r.DNF,
								Cuts          = r.MissedCheckpoints,
								FieldSize     = _fieldSize,
								Bike          = r.Bike,
							})
						end)
						flushedRacers += 1
					end
				end
			end
		end
	end

	print(string.format("[RaceServer] BindToClose: spawned %d stat-saves across %d races", flushedRacers, touchedRaces))

	task.wait(8)
	print("[RaceServer] BindToClose: done")
end)