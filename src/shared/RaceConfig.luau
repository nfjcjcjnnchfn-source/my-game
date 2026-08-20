
local RaceConfig = {}

RaceConfig.HOST_GAMEPASS_ID = 1818513434

RaceConfig.ADMIN_IDS = {284063358, 1935915267, 430011782, 504200815, 777665035, 1818513434}

RaceConfig.ADMIN_GROUP_ID       = 0
RaceConfig.ADMIN_GROUP_MIN_RANK = 255

RaceConfig.PERMISSIONS = {
	PLAYER = 0,
	HOST   = 1,
	ADMIN  = 2,
}

RaceConfig.PHASE = {
	INTERMISSION = "Intermission",
	GATE_PICK    = "GatePick",
	COUNTDOWN    = "Countdown",
	RACING       = "Racing",
	GRACE_PERIOD = "GracePeriod",
	FINISHED     = "Finished",
}

RaceConfig.STATUS = {
	WAITING  = "Waiting",
	ENTRY    = "Entry",
	GATE     = "Gate Pick",
	STARTING = "Starting",
	RACING   = "Racing",
	GRACE    = "Grace",
	FINISHED = "Finished",
	CLOSED   = "Closed",
}

RaceConfig.PENALTY = {
	CUT         = "Cut",
	DNF         = "DNF",
	FALSE_START = "FalseStart",
}

RaceConfig.DNF_REASON = {
	CUTS       = "Too many track cuts",
	TIMEOUT    = "Did not finish in time",
	DISCONNECT = "Disconnected",
	KICKED     = "Removed by admin",
	MANUAL     = "Manual DNF",
}

RaceConfig.IS_PRODUCTION = false

RaceConfig.TIMING = {
	INTERMISSION_DURATION    = RaceConfig.IS_PRODUCTION and 10 or 60,
	ENTRY_WINDOW_DURATION    = 120,
	GATE_PICK_DURATION       = RaceConfig.IS_PRODUCTION and 10 or 60,
	PITBOARD_DURATION        = 30,
	FINAL_COUNTDOWN          = 3,
	LATENCY_BUFFER           = 0.15,
	GRACE_PERIOD_DURATION    = 3,
	RESULTS_DISPLAY_DURATION = RaceConfig.IS_PRODUCTION and 30 or 10,
	-- End a RACING-phase race when no active racer makes checkpoint progress
	-- for this many seconds (stall/AFK watchdog).
	RACING_STALL_TIMEOUT     = 300,
	MIN_RACERS_TO_START      = RaceConfig.IS_PRODUCTION and 2 or 1,
}

RaceConfig.MAX_CUTS_BEFORE_DNF       = 5
RaceConfig.POSITION_PENALTY_PER_CUT  = 1
RaceConfig.FALSE_START_PENALTY_TYPE  = "TIME"
RaceConfig.FALSE_START_TIME_PENALTY  = 5
RaceConfig.FALSE_START_POSITION_PENALTY = 2

RaceConfig.LIMITS = {
	MIN_RACERS            = 1,
	MAX_RACERS            = 40,
	MIN_LAPS              = 1,
	MAX_LAPS              = 99,
	-- 8 slots are permanently occupied by the per-track server races;
	-- the rest are for player-hosted races.
	MAX_ACTIVE_RACES      = 16,
	-- How many server-hosted races run at once (tracks rotate as races end).
	MAX_SERVER_RACES      = 3,
	MAX_HOSTED_PER_PLAYER = 1,
}

RaceConfig.GATE = {
	DROP_DURATION         = 0.3,
	DROP_ANGLE            = 90,
	BIKE_SPAWN_OFFSET     = CFrame.new(0, 2, 0),
	FALSE_START_THRESHOLD = 15,

	WRONG_GATE_GRACE_SEC  = 5,
	ZONE_MONITOR_INTERVAL = 0.5,

	AERIAL_SETTLE_VELOCITY = 5,
}

RaceConfig.RESPAWN = {
	MAX_RESPAWNS_PER_RACE = 10,
	GRACE_WINDOW_SEC      = 5,
	ROLLBACK_TO_LAST_CP   = true,
	ROLLBACK_Y_OFFSET     = 5,
}

RaceConfig.RETRY = {
	ENABLED  = true,
	-- How many retries each racer gets per race.
	MAX_RETRIES = 15,
	COOLDOWN = 0.2,
	COUNTS_AS_CUT = false,
	TIME_PENALTY  = 0,
}

RaceConfig.BIKE_CLASSES = {
	{ Id = "open",     DisplayName = "Open",      Allowed = { "125", "250", "450"} },
	{ Id = "electric", DisplayName = "Electric",  Allowed = { "electric" } },
	{ Id = "mini",     DisplayName = "Mini",      Allowed = { "mini" } },	
	{ Id = "PITBIKE",  DisplayName = "PITBIKE",   Allowed = { "PITBIKE" } },
	{ Id = "125",      DisplayName = "125 Class", Allowed = { "125" } },
	{ Id = "250",      DisplayName = "250 Class", Allowed = { "250" } },
	{ Id = "450",      DisplayName = "450 Class", Allowed = { "450" } },
	{ Id = "500",      DisplayName = "500 Class", Allowed = { "500" } },
}

RaceConfig.DEFAULT_BIKE_CLASS = "open"

RaceConfig.ANTI_CHEAT = {
	MAX_CHECKPOINT_SPEED = 600,
	MAX_Y_DEVIATION      = 50,
	MIN_LAP_TIME         = 5,
	REQUIRE_FORWARD_HIT  = false,
	FORWARD_HIT_DOT_THRESHOLD = 0.5,
	WEBHOOK_VIOLATIONS   = true,
	CP_TOUCHED_DEBOUNCE_SEC = 0.1,
	GLOBAL_CP_DEBOUNCE_SEC  = 0.05,
	SPEED_FLAGS_BEFORE_DNF    = 3,
	REQUIRE_GROUNDED          = true,
	GROUND_RAYCAST_DISTANCE   = 25,
	TRACK_SURFACE_TAG         = "TrackSurface",
	AIR_BYPASS_VELOCITY_Y     = 25,
	OFFTRACK_FLAGS_BEFORE_DNF = 0,

	-- Reject checkpoint touches from players who are NOT seated on a
	-- VehicleSeat or Seat (prevents walking/running through checkpoints).
	REQUIRE_VEHICLE_SEAT       = true,

	-- Max checkpoints a cut may jump forward and still grant progress.
	-- Bigger skips keep the cut penalty but grant NO progress (blocks the
	-- ride-straight-to-the-last-checkpoint finish exploit).
	MAX_CP_SKIP = 0,

	-- A touched checkpoint this many (or fewer) positions BEHIND the rider's
	-- current checkpoint counts as riding the wrong direction (no cut).
	-- Anything further ahead/behind is a forward cut and gets penalized.
	WRONG_DIR_MAX_BACK = 3,

	-- Missing this many checkpoints (or fewer) in one jump is forgiven:
	-- progress granted, missed-CP position penalty only, no cut banner or
	-- DNF strike. Kills "random cuts" from wide corner lines.
	SOFT_MISS_FORGIVE = 1,

	AUDIT_VEHICLE_ENABLED            = true,
	AUDIT_INTERVAL                   = 2,
	AUDIT_GROUND_DISTANCE            = 25,
	AUDIT_AIRBORNE_TICKS_BEFORE_FLAG = 7,
	MAX_AUDIT_HORIZONTAL_SPEED       = 250,
	MAX_AUDIT_Y_JUMP                 = 250,
	AUDIT_FLAGS_BEFORE_DNF           = 0,
}

RaceConfig.RATE_LIMITS = {
	JoinRace               = { rate = 2,   burst = 5 },
	LeaveRace              = { rate = 2,   burst = 5 },
	SelectGate             = { rate = 1,   burst = 3 },
	RetryRace              = { rate = 2,   burst = 3 },
	SpectateRequest        = { rate = 2,   burst = 5 },
	AdminCommand           = { rate = 2,   burst = 5 },
	HostCommand            = { rate = 1,   burst = 3 },

	RequestRaceList        = { rate = 1,   burst = 5 },
	RequestStats           = { rate = 1,   burst = 5 },
	RequestGlobalLB        = { rate = 0.5, burst = 3 },
	RequestTrackRecords    = { rate = 0.5, burst = 3 },
	RequestGateSlots       = { rate = 2,   burst = 5 },
	RequestRaceState       = { rate = 2,   burst = 5 },
	HasGamepass            = { rate = 0.5, burst = 2 },
	GamepassPurchased      = { rate = 0.5, burst = 2 },
	RequestHostRace        = { rate = 0.2, burst = 2 },
}

RaceConfig.SOUNDS = {
	COUNTDOWN_BEEP = "rbxassetid://0",
	GATE_DROP      = "rbxassetid://0",
	LAST_LAP       = "rbxassetid://0",
	RACE_FINISH    = "rbxassetid://0",
	CUT_WARNING    = "rbxassetid://0",
	FALSE_START    = "rbxassetid://0",
	CHECKPOINT_HIT = "rbxassetid://0",
	LAP_COMPLETE   = "rbxassetid://0",
	DNF_ALERT      = "rbxassetid://0",
	PERSONAL_BEST  = "rbxassetid://0",
}

local C3 = Color3.fromRGB

RaceConfig.UI = {
	COLORS = {
		GATE_AVAILABLE = C3(60, 180, 80),
		GATE_TAKEN     = C3(120, 120, 130),
		GATE_SELECTED  = C3(60, 120, 220),

		LIGHT_OFF    = C3(40, 40, 40),
		LIGHT_RED    = C3(220, 40, 40),
		LIGHT_YELLOW = C3(220, 200, 40),
		LIGHT_GREEN  = C3(40, 220, 60),

		CUT_WARNING = C3(255, 200, 60),
		DNF_ALERT   = C3(220, 40, 40),

		IMPROVING = C3(80, 220, 100),
		FALLING   = C3(255, 100, 100),
		NEUTRAL   = C3(255, 255, 255),

		GOLD   = C3(255, 215, 0),
		SILVER = C3(200, 200, 210),
		BRONZE = C3(205, 127, 50),

		BACKGROUND_PRIMARY   = C3(25, 25, 32),
		BACKGROUND_SECONDARY = C3(35, 35, 45),
		BACKGROUND_TERTIARY  = C3(45, 45, 55),

		TEXT_PRIMARY   = C3(255, 255, 255),
		TEXT_SECONDARY = C3(200, 200, 210),
		TEXT_MUTED     = C3(150, 150, 160),

		ACCENT_BLUE  = C3(60, 120, 220),
		ACCENT_GREEN = C3(60, 180, 80),
		ACCENT_RED   = C3(220, 60, 60),

		LOCAL_PLAYER_HIGHLIGHT = C3(40, 60, 100),
	},

	FLAG_WHITE     = "rbxassetid://0",
	FLAG_CHECKERED = "rbxassetid://0",

	PENALTY_DISPLAY_TIME = 3,
	LAP_TIME_DISPLAY     = 2,
	RESULTS_AUTO_CLOSE   = RaceConfig.IS_PRODUCTION and 30 or 7.5,
	NOTIFICATION_FADE    = 0.5,
	DNF_BANNER_DURATION  = 5,

	LEADERBOARD_UPDATE_INTERVAL = 1.5,
	GLOBAL_LB_CACHE_DURATION    = 60,
	GLOBAL_LB_MAX_ENTRIES       = 50,
}

RaceConfig.WEBHOOK = {
	ENABLED = false,
	URL     = "",
}

RaceConfig.REMOTES = {
	"JoinRace",
	"LeaveRace",
	"SelectGate",
	"RetryRace",
	"RaceStateUpdate",
	"CountdownUpdate",
	"LapUpdate",
	"PositionUpdate",
	"PenaltyNotify",
	"RaceFinished",
	"SpectateRequest",
	"SpectateUpdate",
	"GateDropped",
	"AdminCommand",
	"HostCommand",
	"AdminLog",
	"FalseStartNotify",
	"LastLapNotify",
	"RacePhaseUpdate",
	"RaceListUpdate",
	"GamepassPurchased",
	"PlayerStatsUpdate",
	"CutWarning",
	"DNFNotify",
	"VisibilityUpdate",
	"PersonalBestNotify",
	"RaceAnnounce",
	"RaceAnnounceClose",
}

-- PositionUpdate was an UnreliableRemoteEvent, but unreliable packets have a
-- ~900 byte cap and the standings payload exceeds it once enough racers are
-- in — packets got silently dropped and the standings/lap panel froze.
-- At one update per 1.5s a reliable RemoteEvent is cheap.
RaceConfig.REMOTES_UNRELIABLE = {}

RaceConfig.REMOTE_FUNCTIONS = {
	"RequestRaceList",
	"RequestStats",
	"RequestGlobalLeaderboard",
	"RequestGateSlots",
	"RequestRaceState",
	"RequestHostRace",
	"HasGamepass",
	"RequestTrackRecords",
}

RaceConfig.DATASTORE_NAME        = "PlayerRaceStats_v5"
-- Every global-leaderboard OrderedDataStore name is salted with this string.
-- Bumping it (v2 -> v3) resets ALL leaderboards including per-track best-lap
-- records — renaming this is the ONLY way to reset them.
RaceConfig.DATASTORE_LEADERBOARD = "RaceLeaderboards_v5"

local _lbSalt = "_" .. RaceConfig.DATASTORE_LEADERBOARD

RaceConfig.LEADERBOARD_KEYS = {
	MOST_FIRST_PLACE     = "GlobalLB_MostFirst" .. _lbSalt,
	MOST_SECOND_PLACE    = "GlobalLB_MostSecond" .. _lbSalt,
	MOST_THIRD_PLACE     = "GlobalLB_MostThird" .. _lbSalt,
	MOST_RACES_COMPLETED = "GlobalLB_MostRaces" .. _lbSalt,
}

RaceConfig.LEADERBOARD_CATEGORY_MAP = {
	MostFirstPlace     = RaceConfig.LEADERBOARD_KEYS.MOST_FIRST_PLACE,
	MostSecondPlace    = RaceConfig.LEADERBOARD_KEYS.MOST_SECOND_PLACE,
	MostThirdPlace     = RaceConfig.LEADERBOARD_KEYS.MOST_THIRD_PLACE,
	MostRacesCompleted = RaceConfig.LEADERBOARD_KEYS.MOST_RACES_COMPLETED,
}

function RaceConfig.ResolveLeaderboardKey(clientCategory)
	if not clientCategory or clientCategory == "" then
		return RaceConfig.LEADERBOARD_KEYS.MOST_FIRST_PLACE
	end
	if RaceConfig.LEADERBOARD_CATEGORY_MAP[clientCategory] then
		return RaceConfig.LEADERBOARD_CATEGORY_MAP[clientCategory]
	end
	if clientCategory:sub(1, 8) == "BestLap_" then
		return "GlobalLB_" .. clientCategory .. _lbSalt
	end
	-- Unknown category: never pass a raw client string through as a
	-- datastore name (bypasses the salt, reads arbitrary ordered stores).
	return RaceConfig.LEADERBOARD_KEYS.MOST_FIRST_PLACE
end

function RaceConfig.GetBestLapLeaderboardKey(trackId)
	return "GlobalLB_BestLap_" .. trackId .. _lbSalt
end

function RaceConfig.NewRacerData(userId)
	return {
		UserId              = userId,
		GateSlot            = nil,
		SelectedBikeName    = nil,
		CurrentLap          = 0,
		CurrentCheckpoint   = 0,
		CheckpointsHit      = {},
		CheckpointTimes     = {},
		MissedCheckpoints   = 0,
		CutCount            = 0,
		LapTimes            = {},
		LapStartTick        = 0,
		TotalRaceTime       = 0,
		BestLapTime         = math.huge,
		Finished            = false,
		FinishPosition      = nil,
		AdjustedPosition    = nil,
		DNF                 = false,
		DNFReason           = nil,
		FalseStart          = false,
		_lastCheckpointTick = 0,
		_lastRetryTick      = 0,
	}
end

function RaceConfig.NewRaceInstance(raceId, hostType, hostPlayerId, trackId)
	return {
		RaceId         = raceId,
		HostType       = hostType,
		HostPlayerId   = hostPlayerId,
		TrackId        = trackId,
		MaxRacers      = 0,
		LapCount       = 0,
		Password       = nil,

		Phase  = RaceConfig.PHASE.INTERMISSION,
		Status = RaceConfig.STATUS.WAITING,

		Racers     = {},
		Spectators = {},

		StartTime      = 0,
		RaceStartTick  = 0,
		FinishOrder    = {},
		DNFList        = {},
		GateSlots      = {},
		IsPaused       = false,

		TrackName      = "",
		WinnerUserId   = nil,
		GraceStartTick = 0,

		FastestLap = {
			UserId = nil,
			Time   = math.huge,
			Lap    = 0,
		},
	}
end

function RaceConfig.NewPlayerStats()
	return {
		FirstPlaceFinishes  = 0,
		SecondPlaceFinishes = 0,
		ThirdPlaceFinishes  = 0,
		TotalRacesEntered   = 0,
		TotalRacesFinished  = 0,
		TotalDNFs           = 0,
		TotalCuts           = 0,
		TotalLapsCompleted  = 0,
		BestLapTimes        = {},
		BestLapBikes        = {},
		AverageLapTimes     = {},
		TotalLapTimesSum    = {},
		TotalLapTimesCount  = {},
	}
end

function RaceConfig.GetEnabledTracks(TrackConfigModule)
	local enabled = {}
	for _, track in ipairs(TrackConfigModule.Tracks) do
		if track.Enabled ~= false then
			enabled[#enabled + 1] = track
		end
	end
	return enabled
end

RaceConfig.VERSION      = "2.5"
RaceConfig.VERSION_DATE = "2026-04-25"
RaceConfig.SYSTEM_NAME  = "Project MX Racing System"

return RaceConfig