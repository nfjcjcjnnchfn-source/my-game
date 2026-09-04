
local TrackConfig = {}
local Workspace   = game:GetService("Workspace")

TrackConfig.Tracks = {

	{
		Id              = "LACRMAIN",
		DisplayName     = "LACR MX Main",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"LACRMAIN_CP1",
			"LACRMAIN_CP2",
			"LACRMAIN_CP3",
			"LACRMAIN_CP4",
			"LACRMAIN_CP5",
			"LACRMAIN_CP6",
			"LACRMAIN_CP7",
			"LACRMAIN_CP8",
			"LACRMAIN_CP9",
			"LACRMAIN_CP10",
			"LACRMAIN_CP11",
			"LACRMAIN_CP12",
			"LACRMAIN_CP13",
			"LACRMAIN_CP14",
			"LACRMAIN_CP15",
			"LACRMAIN_CP16",
			"LACRMAIN_CP17",
			"LACRMAIN_CP18",
			"LACRMAIN_CP19",
			"LACRMAIN_CP20",
			"LACRMAIN_CP21",
			"LACRMAIN_CP22",
			"LACRMAIN_CP23",
			"LACRMAIN_CP24",
			"LACRMAIN_CP25",
			"LACRMAIN_CP26",
			"LACRMAIN_CP27",
			"LACRMAIN_CP28",
			"LACRMAIN_CP29",
			"LACRMAIN_CP30",
		},

		GateSlotNames = {
			"LACRMAIN_GateSlot1",
			"LACRMAIN_GateSlot2",
			"LACRMAIN_GateSlot3",
			"LACRMAIN_GateSlot4",
			"LACRMAIN_GateSlot5",
			"LACRMAIN_GateSlot6",
			"LACRMAIN_GateSlot7",
			"LACRMAIN_GateSlot8",
			"LACRMAIN_GateSlot9",
			"LACRMAIN_GateSlot10",
			"LACRMAIN_GateSlot11",
			"LACRMAIN_GateSlot12",
			"LACRMAIN_GateSlot13",
			"LACRMAIN_GateSlot14",
			"LACRMAIN_GateSlot15",
			"LACRMAIN_GateSlot16",
			"LACRMAIN_GateSlot17",
			"LACRMAIN_GateSlot18",
			"LACRMAIN_GateSlot19",
			"LACRMAIN_GateSlot20",
			"LACRMAIN_GateSlot21",
			"LACRMAIN_GateSlot22",
			"LACRMAIN_GateSlot23",
			"LACRMAIN_GateSlot24",
			"LACRMAIN_GateSlot25",
			"LACRMAIN_GateSlot26",
			"LACRMAIN_GateSlot27",
			"LACRMAIN_GateSlot28",
			"LACRMAIN_GateSlot29",
			"LACRMAIN_GateSlot30",
			"LACRMAIN_GateSlot31",
			"LACRMAIN_GateSlot32",
			"LACRMAIN_GateSlot33",
			"LACRMAIN_GateSlot34",
		},

		GateModelName   = "LACRMAIN_StartGate",
		StartLineName   = "LACRMAIN_StartLine",
		StagingAreaName = "LACRMAIN_StagingArea",
		ExitSpawnName   = "LACRMAIN_StagingArea",
		FinishLineName  = "LACRMAIN_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "LACRMAIN_CP30",
	},

	{
		Id              = "GLENHELEN",
		DisplayName     = "Glen Helen Raceway",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"GLENHELEN_CP1",
			"GLENHELEN_CP2",
			"GLENHELEN_CP3",
			"GLENHELEN_CP4",
			"GLENHELEN_CP5",
			"GLENHELEN_CP6",
			"GLENHELEN_CP7",
			"GLENHELEN_CP8",
			"GLENHELEN_CP9",
			"GLENHELEN_CP10",
			"GLENHELEN_CP11",
			"GLENHELEN_CP12",
			"GLENHELEN_CP13",
			"GLENHELEN_CP14",
			"GLENHELEN_CP15",
			"GLENHELEN_CP16",
			"GLENHELEN_CP17",
			"GLENHELEN_CP18",
			"GLENHELEN_CP19",
			"GLENHELEN_CP20",
			"GLENHELEN_CP21",
			"GLENHELEN_CP22",
			"GLENHELEN_CP23",
			"GLENHELEN_CP24",
			"GLENHELEN_CP25",
			"GLENHELEN_CP26",
			"GLENHELEN_CP27",
			"GLENHELEN_CP28",
			"GLENHELEN_CP29",
			"GLENHELEN_CP30",
			"GLENHELEN_CP31",
			"GLENHELEN_CP32",
			"GLENHELEN_CP33",
			"GLENHELEN_CP34",
			"GLENHELEN_CP35",
			"GLENHELEN_CP36",
			"GLENHELEN_CP37",
			"GLENHELEN_CP38",
			"GLENHELEN_CP39",
			"GLENHELEN_CP40",
			"GLENHELEN_CP41",
			"GLENHELEN_CP42",
			"GLENHELEN_CP43",
			"GLENHELEN_CP44",
			"GLENHELEN_CP45",
			"GLENHELEN_CP46",
			"GLENHELEN_CP47",
			"GLENHELEN_CP48",
			"GLENHELEN_CP49",
			"GLENHELEN_CP50",
			"GLENHELEN_CP51",
			"GLENHELEN_CP52",
			"GLENHELEN_CP53",
			"GLENHELEN_CP54",
			"GLENHELEN_CP55",
			"GLENHELEN_CP56",
			"GLENHELEN_CP57",
			"GLENHELEN_CP58",
			"GLENHELEN_CP59",
			"GLENHELEN_CP60",
			"GLENHELEN_CP61",
		},

		GateSlotNames = {
			"GLENHELEN_GateSlot1",
			"GLENHELEN_GateSlot2",
			"GLENHELEN_GateSlot3",
			"GLENHELEN_GateSlot4",
			"GLENHELEN_GateSlot5",
			"GLENHELEN_GateSlot6",
			"GLENHELEN_GateSlot7",
			"GLENHELEN_GateSlot8",
			"GLENHELEN_GateSlot9",
			"GLENHELEN_GateSlot10",
			"GLENHELEN_GateSlot11",
			"GLENHELEN_GateSlot12",
			"GLENHELEN_GateSlot13",
			"GLENHELEN_GateSlot14",
			"GLENHELEN_GateSlot15",
			"GLENHELEN_GateSlot16",
			"GLENHELEN_GateSlot17",
			"GLENHELEN_GateSlot18",
			"GLENHELEN_GateSlot19",
			"GLENHELEN_GateSlot20",
			"GLENHELEN_GateSlot21",
			"GLENHELEN_GateSlot22",
			"GLENHELEN_GateSlot23",
			"GLENHELEN_GateSlot24",
			"GLENHELEN_GateSlot25",
			"GLENHELEN_GateSlot26",
			"GLENHELEN_GateSlot27",
			"GLENHELEN_GateSlot28",
			"GLENHELEN_GateSlot29",
			"GLENHELEN_GateSlot30",
			"GLENHELEN_GateSlot31",
			"GLENHELEN_GateSlot32",
			"GLENHELEN_GateSlot33",
			"GLENHELEN_GateSlot34",
		},

		GateModelName   = "GLENHELEN_StartGate",
		StartLineName   = "GLENHELEN_StartLine",
		StagingAreaName = "GLENHELEN_StagingArea",
		ExitSpawnName   = "GLENHELEN_StagingArea",
		FinishLineName  = "GLENHELEN_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "GLENHELEN_CP50",
	},
	
	{
		Id              = "LACRMXVET",
		DisplayName     = "LACR MX VET",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"LACRMXVET_CP1",
			"LACRMXVET_CP2",
			"LACRMXVET_CP3",
			"LACRMXVET_CP4",
			"LACRMXVET_CP5",
			"LACRMXVET_CP6",
			"LACRMXVET_CP7",
			"LACRMXVET_CP8",
			"LACRMXVET_CP9",
			"LACRMXVET_CP10",
			"LACRMXVET_CP11",
			"LACRMXVET_CP12",
			"LACRMXVET_CP13",
			"LACRMXVET_CP14",
			"LACRMXVET_CP15",
			"LACRMXVET_CP16",
			"LACRMXVET_CP17",
			"LACRMXVET_CP18",
			"LACRMXVET_CP19",
		},

		GateSlotNames = {
			"LACRMXVET_GateSlot1",
			"LACRMXVET_GateSlot2",
			"LACRMXVET_GateSlot3",
			"LACRMXVET_GateSlot4",
			"LACRMXVET_GateSlot5",
			"LACRMXVET_GateSlot6",
			"LACRMXVET_GateSlot7",
			"LACRMXVET_GateSlot8",
			"LACRMXVET_GateSlot9",
			"LACRMXVET_GateSlot10",
			"LACRMXVET_GateSlot11",
			"LACRMXVET_GateSlot12",
			"LACRMXVET_GateSlot13",
			"LACRMXVET_GateSlot14",
			"LACRMXVET_GateSlot15",
			"LACRMXVET_GateSlot16",
			"LACRMXVET_GateSlot17",
			"LACRMXVET_GateSlot18",
			"LACRMXVET_GateSlot19",
			"LACRMXVET_GateSlot20",
			"LACRMXVET_GateSlot21",
			"LACRMXVET_GateSlot22",
			"LACRMXVET_GateSlot23",
			"LACRMXVET_GateSlot24",
			"LACRMXVET_GateSlot25",
			"LACRMXVET_GateSlot26",
			"LACRMXVET_GateSlot27",
			"LACRMXVET_GateSlot28",
			"LACRMXVET_GateSlot29",
			"LACRMXVET_GateSlot30",
			"LACRMXVET_GateSlot31",
			"LACRMXVET_GateSlot32",
			"LACRMXVET_GateSlot33",
			"LACRMXVET_GateSlot34",
		},

		GateModelName   = "LACRMXVET_StartGate",
		StartLineName   = "LACRMXVET_StartLine",
		StagingAreaName = "LACRMXVET_StagingArea",
		ExitSpawnName   = "LACRMXVET_StagingArea",
		FinishLineName  = "LACRMXVET_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "LACRMXVET_CP19",
	},
	
	{
		Id              = "ANAHEIMSX",
		DisplayName     = "ANAHEIM SUPERCROSS",
		Enabled         = true,
		MaxRacers       = 20,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"ANAHEIMSX_CP1",
			"ANAHEIMSX_CP2",
			"ANAHEIMSX_CP3",
			"ANAHEIMSX_CP4",
			"ANAHEIMSX_CP5",
			"ANAHEIMSX_CP6",
			"ANAHEIMSX_CP7",
			"ANAHEIMSX_CP8",
			"ANAHEIMSX_CP9",
			"ANAHEIMSX_CP10",
			"ANAHEIMSX_CP11",
			"ANAHEIMSX_CP12",
			"ANAHEIMSX_CP13",
			"ANAHEIMSX_CP14",
			"ANAHEIMSX_CP15",
			"ANAHEIMSX_CP16",
			"ANAHEIMSX_CP17",
			"ANAHEIMSX_CP18",
			"ANAHEIMSX_CP19",
			"ANAHEIMSX_CP20",
			"ANAHEIMSX_CP21",
			"ANAHEIMSX_CP22",
			"ANAHEIMSX_CP23",
			"ANAHEIMSX_CP24",
			"ANAHEIMSX_CP25",
			"ANAHEIMSX_CP26",
			"ANAHEIMSX_CP27",
			"ANAHEIMSX_CP28",
			"ANAHEIMSX_CP29",
		},

		GateSlotNames = {
			"ANAHEIMSX_GateSlot1",
			"ANAHEIMSX_GateSlot2",
			"ANAHEIMSX_GateSlot3",
			"ANAHEIMSX_GateSlot4",
			"ANAHEIMSX_GateSlot5",
			"ANAHEIMSX_GateSlot6",
			"ANAHEIMSX_GateSlot7",
			"ANAHEIMSX_GateSlot8",
			"ANAHEIMSX_GateSlot9",
			"ANAHEIMSX_GateSlot10",
			"ANAHEIMSX_GateSlot11",
			"ANAHEIMSX_GateSlot12",
			"ANAHEIMSX_GateSlot13",
			"ANAHEIMSX_GateSlot14",
			"ANAHEIMSX_GateSlot15",
			"ANAHEIMSX_GateSlot16",
			"ANAHEIMSX_GateSlot17",
			"ANAHEIMSX_GateSlot18",
			"ANAHEIMSX_GateSlot19",
			"ANAHEIMSX_GateSlot20",
		},

		GateModelName   = "ANAHEIMSX_StartGate",
		StartLineName   = "ANAHEIMSX_StartLine",
		StagingAreaName = "ANAHEIMSX_StagingArea",
		ExitSpawnName   = "ANAHEIMSX_StagingArea",
		FinishLineName  = "ANAHEIMSX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "ANAHEIMSX_CP29",
	},
	
	{
		Id              = "LEDVILLEMX",
		DisplayName     = "LEDVILLE MX",
		Enabled         = true,
		MaxRacers       = 27,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"LEDVILLEMX_CP1",
			"LEDVILLEMX_CP2",
			"LEDVILLEMX_CP3",
			"LEDVILLEMX_CP4",
			"LEDVILLEMX_CP5",
			"LEDVILLEMX_CP6",
			"LEDVILLEMX_CP7",
			"LEDVILLEMX_CP8",
			"LEDVILLEMX_CP9",
			"LEDVILLEMX_CP10",
			"LEDVILLEMX_CP11",
			"LEDVILLEMX_CP12",
			"LEDVILLEMX_CP13",
			"LEDVILLEMX_CP14",
			"LEDVILLEMX_CP15",
			"LEDVILLEMX_CP16",
			"LEDVILLEMX_CP17",
			"LEDVILLEMX_CP18",
			"LEDVILLEMX_CP19",
			"LEDVILLEMX_CP20",
			"LEDVILLEMX_CP21",
			"LEDVILLEMX_CP22",
			"LEDVILLEMX_CP23",
			"LEDVILLEMX_CP24",
			"LEDVILLEMX_CP25",
			"LEDVILLEMX_CP26",
			"LEDVILLEMX_CP27",
			"LEDVILLEMX_CP28",
			"LEDVILLEMX_CP29",
			"LEDVILLEMX_CP30",
			"LEDVILLEMX_CP31",
			"LEDVILLEMX_CP32",
			"LEDVILLEMX_CP33",
			"LEDVILLEMX_CP34",
			"LEDVILLEMX_CP35",
			"LEDVILLEMX_CP36",
		},

		GateSlotNames = {
			"LEDVILLEMX_GateSlot1",
			"LEDVILLEMX_GateSlot2",
			"LEDVILLEMX_GateSlot3",
			"LEDVILLEMX_GateSlot4",
			"LEDVILLEMX_GateSlot5",
			"LEDVILLEMX_GateSlot6",
			"LEDVILLEMX_GateSlot7",
			"LEDVILLEMX_GateSlot8",
			"LEDVILLEMX_GateSlot9",
			"LEDVILLEMX_GateSlot10",
			"LEDVILLEMX_GateSlot11",
			"LEDVILLEMX_GateSlot12",
			"LEDVILLEMX_GateSlot13",
			"LEDVILLEMX_GateSlot14",
			"LEDVILLEMX_GateSlot15",
			"LEDVILLEMX_GateSlot16",
			"LEDVILLEMX_GateSlot17",
			"LEDVILLEMX_GateSlot18",
			"LEDVILLEMX_GateSlot19",
			"LEDVILLEMX_GateSlot20",
			"LEDVILLEMX_GateSlot21",
			"LEDVILLEMX_GateSlot22",
			"LEDVILLEMX_GateSlot23",
			"LEDVILLEMX_GateSlot24",
			"LEDVILLEMX_GateSlot25",
			"LEDVILLEMX_GateSlot26",
			"LEDVILLEMX_GateSlot27",
		},

		GateModelName   = "LEDVILLEMX_StartGate",
		StartLineName   = "LEDVILLEMX_StartLine",
		StagingAreaName = "LEDVILLEMX_StagingArea",
		ExitSpawnName   = "LEDVILLEMX_StagingArea",
		FinishLineName  = "LEDVILLEMX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "LEDVILLEMX_CP35",
	},
	
	{
		Id              = "ALPINEHILLMX",
		DisplayName     = "Alpine Hill MX",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"ALPINEHILLMX_CP1",
			"ALPINEHILLMX_CP2",
			"ALPINEHILLMX_CP3",
			"ALPINEHILLMX_CP4",
			"ALPINEHILLMX_CP5",
			"ALPINEHILLMX_CP6",
			"ALPINEHILLMX_CP7",
			"ALPINEHILLMX_CP8",
			"ALPINEHILLMX_CP9",
			"ALPINEHILLMX_CP10",
			"ALPINEHILLMX_CP11",
			"ALPINEHILLMX_CP12",
			"ALPINEHILLMX_CP13",
			"ALPINEHILLMX_CP14",
			"ALPINEHILLMX_CP15",
			"ALPINEHILLMX_CP16",
			"ALPINEHILLMX_CP17",
			"ALPINEHILLMX_CP18",
			"ALPINEHILLMX_CP19",
			"ALPINEHILLMX_CP20",
			"ALPINEHILLMX_CP21",
			"ALPINEHILLMX_CP22",
			"ALPINEHILLMX_CP23",
			"ALPINEHILLMX_CP24",
			"ALPINEHILLMX_CP25",
			"ALPINEHILLMX_CP26",
			"ALPINEHILLMX_CP27",
			"ALPINEHILLMX_CP28",
			"ALPINEHILLMX_CP29",
			"ALPINEHILLMX_CP30",
			"ALPINEHILLMX_CP31",
			"ALPINEHILLMX_CP32",
			"ALPINEHILLMX_CP33",
			"ALPINEHILLMX_CP34",
			"ALPINEHILLMX_CP35",
			"ALPINEHILLMX_CP36",
			"ALPINEHILLMX_CP37",
			"ALPINEHILLMX_CP38",
			"ALPINEHILLMX_CP39",
			"ALPINEHILLMX_CP40",
			"ALPINEHILLMX_CP41",
			"ALPINEHILLMX_CP42",
			"ALPINEHILLMX_CP43",
			"ALPINEHILLMX_CP44",
			"ALPINEHILLMX_CP45",
			"ALPINEHILLMX_CP46",
			"ALPINEHILLMX_CP47",
			"ALPINEHILLMX_CP48",
			"ALPINEHILLMX_CP49",
			"ALPINEHILLMX_CP50",
			"ALPINEHILLMX_CP51",
			"ALPINEHILLMX_CP52",
			"ALPINEHILLMX_CP53",
			"ALPINEHILLMX_CP54",
			"ALPINEHILLMX_CP55",
			"ALPINEHILLMX_CP56",
			"ALPINEHILLMX_CP57",
			"ALPINEHILLMX_CP58",
			"ALPINEHILLMX_CP59",
			"ALPINEHILLMX_CP60",
			"ALPINEHILLMX_CP61",
			"ALPINEHILLMX_CP62",
			"ALPINEHILLMX_CP63",
			"ALPINEHILLMX_CP64",
			"ALPINEHILLMX_CP65",
			"ALPINEHILLMX_CP66",
			"ALPINEHILLMX_CP67",
			"ALPINEHILLMX_CP68",
			"ALPINEHILLMX_CP69",
			"ALPINEHILLMX_CP70",
			"ALPINEHILLMX_CP71",
			"ALPINEHILLMX_CP72",
			"ALPINEHILLMX_CP73",
			"ALPINEHILLMX_CP74",
			"ALPINEHILLMX_CP75",
			"ALPINEHILLMX_CP76",
		},

		GateSlotNames = {
			"ALPINEHILLMX_GateSlot1",
			"ALPINEHILLMX_GateSlot2",
			"ALPINEHILLMX_GateSlot3",
			"ALPINEHILLMX_GateSlot4",
			"ALPINEHILLMX_GateSlot5",
			"ALPINEHILLMX_GateSlot6",
			"ALPINEHILLMX_GateSlot7",
			"ALPINEHILLMX_GateSlot8",
			"ALPINEHILLMX_GateSlot9",
			"ALPINEHILLMX_GateSlot10",
			"ALPINEHILLMX_GateSlot11",
			"ALPINEHILLMX_GateSlot12",
			"ALPINEHILLMX_GateSlot13",
			"ALPINEHILLMX_GateSlot14",
			"ALPINEHILLMX_GateSlot15",
			"ALPINEHILLMX_GateSlot16",
			"ALPINEHILLMX_GateSlot17",
			"ALPINEHILLMX_GateSlot18",
			"ALPINEHILLMX_GateSlot19",
			"ALPINEHILLMX_GateSlot20",
			"ALPINEHILLMX_GateSlot21",
			"ALPINEHILLMX_GateSlot22",
			"ALPINEHILLMX_GateSlot23",
			"ALPINEHILLMX_GateSlot24",
			"ALPINEHILLMX_GateSlot25",
			"ALPINEHILLMX_GateSlot26",
			"ALPINEHILLMX_GateSlot27",
			"ALPINEHILLMX_GateSlot28",
			"ALPINEHILLMX_GateSlot29",
			"ALPINEHILLMX_GateSlot30",
			"ALPINEHILLMX_GateSlot31",
			"ALPINEHILLMX_GateSlot32",
			"ALPINEHILLMX_GateSlot33",
			"ALPINEHILLMX_GateSlot34",
		},

		GateModelName   = "ALPINEHILLMX_StartGate",
		StartLineName   = "ALPINEHILLMX_StartLine",
		StagingAreaName = "ALPINEHILLMX_StagingArea",
		ExitSpawnName   = "ALPINEHILLMX_StagingArea",
		FinishLineName  = "ALPINEHILLMX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "ALPINEHILLMX_CP76", 
	},

	{
		Id              = "REDBUDMX",
		DisplayName     = "REDBUD MX",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

			CheckpointNames = {
			"REDBUDMX_CP1",
			"REDBUDMX_CP2",
			"REDBUDMX_CP3",
			"REDBUDMX_CP4",
			"REDBUDMX_CP5",
			"REDBUDMX_CP6",
			"REDBUDMX_CP7",
			"REDBUDMX_CP8",
			"REDBUDMX_CP9",
			"REDBUDMX_CP10",
			"REDBUDMX_CP11",
			"REDBUDMX_CP12",
			"REDBUDMX_CP13",
			"REDBUDMX_CP14",
			"REDBUDMX_CP15",
			"REDBUDMX_CP16",
			"REDBUDMX_CP17",
			"REDBUDMX_CP18",
			"REDBUDMX_CP19",
			"REDBUDMX_CP20",
			"REDBUDMX_CP21",
			"REDBUDMX_CP22",
			"REDBUDMX_CP23",
			"REDBUDMX_CP24",
			"REDBUDMX_CP25",
			"REDBUDMX_CP26",
			"REDBUDMX_CP27",
			"REDBUDMX_CP28",
			"REDBUDMX_CP29",
			"REDBUDMX_CP30",
			"REDBUDMX_CP31",
			"REDBUDMX_CP32",
			"REDBUDMX_CP33",
			"REDBUDMX_CP34",
			"REDBUDMX_CP35",
			"REDBUDMX_CP36",
			"REDBUDMX_CP37",
			"REDBUDMX_CP38",
			"REDBUDMX_CP39",
			"REDBUDMX_CP40",
			"REDBUDMX_CP41",
			"REDBUDMX_CP42",
			"REDBUDMX_CP43",
			"REDBUDMX_CP44",
			"REDBUDMX_CP45",
		},

		GateSlotNames = {
			"REDBUDMX_GateSlot1",
			"REDBUDMX_GateSlot2",
			"REDBUDMX_GateSlot3",
			"REDBUDMX_GateSlot4",
			"REDBUDMX_GateSlot5",
			"REDBUDMX_GateSlot6",
			"REDBUDMX_GateSlot7",
			"REDBUDMX_GateSlot8",
			"REDBUDMX_GateSlot9",
			"REDBUDMX_GateSlot10",
			"REDBUDMX_GateSlot11",
			"REDBUDMX_GateSlot12",
			"REDBUDMX_GateSlot13",
			"REDBUDMX_GateSlot14",
			"REDBUDMX_GateSlot15",
			"REDBUDMX_GateSlot16",
			"REDBUDMX_GateSlot17",
			"REDBUDMX_GateSlot18",
			"REDBUDMX_GateSlot19",
			"REDBUDMX_GateSlot20",
			"REDBUDMX_GateSlot21",
			"REDBUDMX_GateSlot22",
			"REDBUDMX_GateSlot23",
			"REDBUDMX_GateSlot24",
			"REDBUDMX_GateSlot25",
			"REDBUDMX_GateSlot26",
			"REDBUDMX_GateSlot27",
			"REDBUDMX_GateSlot28",
			"REDBUDMX_GateSlot29",
			"REDBUDMX_GateSlot30",
			"REDBUDMX_GateSlot31",
			"REDBUDMX_GateSlot32",
			"REDBUDMX_GateSlot33",
			"REDBUDMX_GateSlot34",
		},

		GateModelName   = "REDBUDMX_StartGate",
		StartLineName   = "REDBUDMX_StartLine",
		StagingAreaName = "REDBUDMX_StagingArea",
		ExitSpawnName   = "REDBUDMX_StagingArea",
		FinishLineName  = "REDBUDMX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "REDBUDMX_CP42",
	},
	
	{
		Id              = "WILDFIREMX",
		DisplayName     = "Wildfire MX",
		Enabled         = true,
		MaxRacers       = 29,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"WILDFIREMX_CP1",
			"WILDFIREMX_CP2",
			"WILDFIREMX_CP3",
			"WILDFIREMX_CP4",
			"WILDFIREMX_CP5",
			"WILDFIREMX_CP6",
			"WILDFIREMX_CP7",
			"WILDFIREMX_CP8",
			"WILDFIREMX_CP9",
			"WILDFIREMX_CP10",
			"WILDFIREMX_CP11",
			"WILDFIREMX_CP12",
			"WILDFIREMX_CP13",
			"WILDFIREMX_CP14",
			"WILDFIREMX_CP15",
			"WILDFIREMX_CP16",
			"WILDFIREMX_CP17",
			"WILDFIREMX_CP18",
			"WILDFIREMX_CP19",
			"WILDFIREMX_CP20",
			"WILDFIREMX_CP21",
			"WILDFIREMX_CP22",
			"WILDFIREMX_CP23",
			"WILDFIREMX_CP24",
			"WILDFIREMX_CP25",
			"WILDFIREMX_CP26",
			"WILDFIREMX_CP27",
			"WILDFIREMX_CP28",
			"WILDFIREMX_CP29",
			"WILDFIREMX_CP30",
			"WILDFIREMX_CP31",
			"WILDFIREMX_CP32",
			"WILDFIREMX_CP33",
			"WILDFIREMX_CP34",
			"WILDFIREMX_CP35",
			"WILDFIREMX_CP36",
			"WILDFIREMX_CP37",
			"WILDFIREMX_CP38",
			"WILDFIREMX_CP39",
			"WILDFIREMX_CP40",
			"WILDFIREMX_CP41",
			"WILDFIREMX_CP42",
			"WILDFIREMX_CP43",
			"WILDFIREMX_CP44",
			"WILDFIREMX_CP45",
			"WILDFIREMX_CP46",
			"WILDFIREMX_CP47",
			"WILDFIREMX_CP48",
		},

		GateSlotNames = {
			"WILDFIREMX_GateSlot1",
			"WILDFIREMX_GateSlot2",
			"WILDFIREMX_GateSlot3",
			"WILDFIREMX_GateSlot4",
			"WILDFIREMX_GateSlot5",
			"WILDFIREMX_GateSlot6",
			"WILDFIREMX_GateSlot7",
			"WILDFIREMX_GateSlot8",
			"WILDFIREMX_GateSlot9",
			"WILDFIREMX_GateSlot10",
			"WILDFIREMX_GateSlot11",
			"WILDFIREMX_GateSlot12",
			"WILDFIREMX_GateSlot13",
			"WILDFIREMX_GateSlot14",
			"WILDFIREMX_GateSlot15",
			"WILDFIREMX_GateSlot16",
			"WILDFIREMX_GateSlot17",
			"WILDFIREMX_GateSlot18",
			"WILDFIREMX_GateSlot19",
			"WILDFIREMX_GateSlot20",
			"WILDFIREMX_GateSlot21",
			"WILDFIREMX_GateSlot22",
			"WILDFIREMX_GateSlot23",
			"WILDFIREMX_GateSlot24",
			"WILDFIREMX_GateSlot25",
			"WILDFIREMX_GateSlot26",
			"WILDFIREMX_GateSlot27",
			"WILDFIREMX_GateSlot28",
			"WILDFIREMX_GateSlot29",
		},

		GateModelName   = "WILDFIREMX_StartGate",
		StartLineName   = "WILDFIREMX_StartLine",
		StagingAreaName = "WILDFIREMX_StagingArea",
		ExitSpawnName   = "WILDFIREMX_StagingArea",
		FinishLineName  = "WILDFIREMX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "WILDFIREMX_CP47"
	},
	
	{
		Id              = "SIERRACRESTMX",
		DisplayName     = "Sierra Crest MX",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"SIERRACRESTMX_CP1",
			"SIERRACRESTMX_CP2",
			"SIERRACRESTMX_CP3",
			"SIERRACRESTMX_CP4",
			"SIERRACRESTMX_CP5",
			"SIERRACRESTMX_CP6",
			"SIERRACRESTMX_CP7",
			"SIERRACRESTMX_CP8",
			"SIERRACRESTMX_CP9",
			"SIERRACRESTMX_CP10",
			"SIERRACRESTMX_CP11",
			"SIERRACRESTMX_CP12",
			"SIERRACRESTMX_CP13",
			"SIERRACRESTMX_CP14",
			"SIERRACRESTMX_CP15",
			"SIERRACRESTMX_CP16",
			"SIERRACRESTMX_CP17",
			"SIERRACRESTMX_CP18",
			"SIERRACRESTMX_CP19",
			"SIERRACRESTMX_CP20",
			"SIERRACRESTMX_CP21",
			"SIERRACRESTMX_CP22",
			"SIERRACRESTMX_CP23",
			"SIERRACRESTMX_CP24",
			"SIERRACRESTMX_CP25",
			"SIERRACRESTMX_CP26",
			"SIERRACRESTMX_CP27",
			"SIERRACRESTMX_CP28",
			"SIERRACRESTMX_CP29",
			"SIERRACRESTMX_CP30",
			"SIERRACRESTMX_CP31",
			"SIERRACRESTMX_CP32",
			"SIERRACRESTMX_CP33",
			"SIERRACRESTMX_CP34",
			"SIERRACRESTMX_CP35",
			"SIERRACRESTMX_CP36",
			"SIERRACRESTMX_CP37",
			"SIERRACRESTMX_CP38",
			"SIERRACRESTMX_CP39",
			"SIERRACRESTMX_CP40",
			"SIERRACRESTMX_CP41",
			"SIERRACRESTMX_CP42",
			"SIERRACRESTMX_CP43",
			"SIERRACRESTMX_CP44",
			"SIERRACRESTMX_CP45",
			"SIERRACRESTMX_CP46",
			"SIERRACRESTMX_CP47",
			"SIERRACRESTMX_CP48",
			"SIERRACRESTMX_CP49",
			"SIERRACRESTMX_CP50",
		},

		GateSlotNames = {
			"SIERRACRESTMX_GateSlot1",
			"SIERRACRESTMX_GateSlot2",
			"SIERRACRESTMX_GateSlot3",
			"SIERRACRESTMX_GateSlot4",
			"SIERRACRESTMX_GateSlot5",
			"SIERRACRESTMX_GateSlot6",
			"SIERRACRESTMX_GateSlot7",
			"SIERRACRESTMX_GateSlot8",
			"SIERRACRESTMX_GateSlot9",
			"SIERRACRESTMX_GateSlot10",
			"SIERRACRESTMX_GateSlot11",
			"SIERRACRESTMX_GateSlot12",
			"SIERRACRESTMX_GateSlot13",
			"SIERRACRESTMX_GateSlot14",
			"SIERRACRESTMX_GateSlot15",
			"SIERRACRESTMX_GateSlot16",
			"SIERRACRESTMX_GateSlot17",
			"SIERRACRESTMX_GateSlot18",
			"SIERRACRESTMX_GateSlot19",
			"SIERRACRESTMX_GateSlot20",
			"SIERRACRESTMX_GateSlot21",
			"SIERRACRESTMX_GateSlot22",
			"SIERRACRESTMX_GateSlot23",
			"SIERRACRESTMX_GateSlot24",
			"SIERRACRESTMX_GateSlot25",
			"SIERRACRESTMX_GateSlot26",
			"SIERRACRESTMX_GateSlot27",
			"SIERRACRESTMX_GateSlot28",
			"SIERRACRESTMX_GateSlot29",
			"SIERRACRESTMX_GateSlot30",
			"SIERRACRESTMX_GateSlot31",
			"SIERRACRESTMX_GateSlot32",
			"SIERRACRESTMX_GateSlot33",
			"SIERRACRESTMX_GateSlot34",
		},

		GateModelName   = "SIERRACRESTMX_StartGate",
		StartLineName   = "SIERRACRESTMX_StartLine",
		StagingAreaName = "SIERRACRESTMX_StagingArea",
		ExitSpawnName   = "SIERRACRESTMX_StagingArea",
		FinishLineName  = "SIERRACRESTMX_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "SIERRACRESTMX_CP50",
	},
	
	{
		Id              = "FOXRACEWAY",
		DisplayName     = "Fox Raceway",
		Enabled         = true,
		MaxRacers       = 34,
		DefaultLaps     = 4,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"FOXRACEWAY_CP1",
			"FOXRACEWAY_CP2",
			"FOXRACEWAY_CP3",
			"FOXRACEWAY_CP4",
			"FOXRACEWAY_CP5",
			"FOXRACEWAY_CP6",
			"FOXRACEWAY_CP7",
			"FOXRACEWAY_CP8",
			"FOXRACEWAY_CP9",
			"FOXRACEWAY_CP10",
			"FOXRACEWAY_CP11",
			"FOXRACEWAY_CP12",
			"FOXRACEWAY_CP13",
			"FOXRACEWAY_CP14",
			"FOXRACEWAY_CP15",
			"FOXRACEWAY_CP16",
			"FOXRACEWAY_CP17",
			"FOXRACEWAY_CP18",
			"FOXRACEWAY_CP19",
			"FOXRACEWAY_CP20",
			"FOXRACEWAY_CP21",
			"FOXRACEWAY_CP22",
			"FOXRACEWAY_CP23",
			"FOXRACEWAY_CP24",
			"FOXRACEWAY_CP25",
			"FOXRACEWAY_CP26",
			"FOXRACEWAY_CP27",
			"FOXRACEWAY_CP28",
			"FOXRACEWAY_CP29",
			"FOXRACEWAY_CP30",
			"FOXRACEWAY_CP31",
			"FOXRACEWAY_CP32",
			"FOXRACEWAY_CP33",
			"FOXRACEWAY_CP34",
			"FOXRACEWAY_CP35",
			"FOXRACEWAY_CP36",
			"FOXRACEWAY_CP37",
			"FOXRACEWAY_CP38",
			"FOXRACEWAY_CP39",
			"FOXRACEWAY_CP40",
			"FOXRACEWAY_CP41",
			"FOXRACEWAY_CP42",
			"FOXRACEWAY_CP43",
			"FOXRACEWAY_CP44",
			"FOXRACEWAY_CP45",
			"FOXRACEWAY_CP46",
			"FOXRACEWAY_CP47",
			"FOXRACEWAY_CP48",
			"FOXRACEWAY_CP49",
			"FOXRACEWAY_CP50",
			"FOXRACEWAY_CP51",
			"FOXRACEWAY_CP52",
			"FOXRACEWAY_CP53",
			"FOXRACEWAY_CP54",
			"FOXRACEWAY_CP55",
			"FOXRACEWAY_CP56",
			"FOXRACEWAY_CP57",
			"FOXRACEWAY_CP58",
			"FOXRACEWAY_CP59",
			"FOXRACEWAY_CP60",
		},

		GateSlotNames = {
			"FOXRACEWAY_GateSlot1",
			"FOXRACEWAY_GateSlot2",
			"FOXRACEWAY_GateSlot3",
			"FOXRACEWAY_GateSlot4",
			"FOXRACEWAY_GateSlot5",
			"FOXRACEWAY_GateSlot6",
			"FOXRACEWAY_GateSlot7",
			"FOXRACEWAY_GateSlot8",
			"FOXRACEWAY_GateSlot9",
			"FOXRACEWAY_GateSlot10",
			"FOXRACEWAY_GateSlot11",
			"FOXRACEWAY_GateSlot12",
			"FOXRACEWAY_GateSlot13",
			"FOXRACEWAY_GateSlot14",
			"FOXRACEWAY_GateSlot15",
			"FOXRACEWAY_GateSlot16",
			"FOXRACEWAY_GateSlot17",
			"FOXRACEWAY_GateSlot18",
			"FOXRACEWAY_GateSlot19",
			"FOXRACEWAY_GateSlot20",
			"FOXRACEWAY_GateSlot21",
			"FOXRACEWAY_GateSlot22",
			"FOXRACEWAY_GateSlot23",
			"FOXRACEWAY_GateSlot24",
			"FOXRACEWAY_GateSlot25",
			"FOXRACEWAY_GateSlot26",
			"FOXRACEWAY_GateSlot27",
			"FOXRACEWAY_GateSlot28",
			"FOXRACEWAY_GateSlot29",
			"FOXRACEWAY_GateSlot30",
			"FOXRACEWAY_GateSlot31",
			"FOXRACEWAY_GateSlot32",
			"FOXRACEWAY_GateSlot33",
			"FOXRACEWAY_GateSlot34",
		},

		GateModelName   = "FOXRACEWAY_StartGate",
		StartLineName   = "FOXRACEWAY_StartLine",
		StagingAreaName = "FOXRACEWAY_StagingArea",
		ExitSpawnName   = "FOXRACEWAY_StagingArea",
		FinishLineName  = "FOXRACEWAY_FinishLine",
		Thumbnail       = "rbxassetid://130128332606089",
		FinishLineAfter = "FOXRACEWAY_CP44",
	},
	
	{
		Id              = "track2_placeholder",
		DisplayName     = "Track 2 (Placeholder)",
		Enabled         = false,
		MaxRacers       = 8,
		DefaultLaps     = 3,
		MaxLaps         = 50,
		GraceTimerSeconds = 120,

		CheckpointNames = {
			"track2_placeholder_cp1", "track2_placeholder_cp2", "track2_placeholder_cp3",
			"track2_placeholder_cp4", "track2_placeholder_cp5",
		},

		GateSlotNames = {
			"track2_placeholder_gate1", "track2_placeholder_gate2",
			"track2_placeholder_gate3", "track2_placeholder_gate4",
			"track2_placeholder_gate5", "track2_placeholder_gate6",
			"track2_placeholder_gate7", "track2_placeholder_gate8",
		},

		GateModelName   = "Gate",
		StartLineName   = "track2_placeholder_startline",
		StagingAreaName = "track2_placeholder_staging",
		ExitSpawnName   = "track2_placeholder_exitspawn",
		Thumbnail       = "rbxassetid://0",
	},

}

TrackConfig.ById = {}
for _, track in ipairs(TrackConfig.Tracks) do
	TrackConfig.ById[track.Id] = track
end

function TrackConfig.GetTrack(trackId)
	return TrackConfig.ById[trackId]
end

function TrackConfig.GetEnabledTracks()
	local enabled = {}
	for _, track in ipairs(TrackConfig.Tracks) do
		if track.Enabled ~= false then
			enabled[#enabled + 1] = track
		end
	end
	return enabled
end

function TrackConfig.GetRandomTrack(excludeTrackId)
	local enabled = TrackConfig.GetEnabledTracks()
	if #enabled == 0 then return nil end
	if #enabled == 1 then return enabled[1] end

	if excludeTrackId then
		local filtered = {}
		for _, track in ipairs(enabled) do
			if track.Id ~= excludeTrackId then
				filtered[#filtered + 1] = track
			end
		end
		if #filtered > 0 then enabled = filtered end
	end

	return enabled[math.random(#enabled)]
end

function TrackConfig.ValidateTrack(trackId)
	local track = TrackConfig.GetTrack(trackId)
	if not track then
		return false, { "Track '" .. tostring(trackId) .. "' not found in TrackConfig" }
	end

	local errors = {}

	local function CheckPartList(nameList, label)
		for index, partName in ipairs(nameList) do
			if not Workspace:FindFirstChild(partName, true) then
				errors[#errors + 1] = label .. " missing (index " .. index .. "): " .. partName
			end
		end
	end

	local function CheckSinglePart(fieldKey, label)
		local partName = track[fieldKey]
		if partName and partName ~= "" then
			if not Workspace:FindFirstChild(partName, true) then
				errors[#errors + 1] = label .. " missing: " .. partName
			end
		end
	end

	CheckPartList(track.CheckpointNames, "Checkpoint")
	CheckPartList(track.GateSlotNames, "Gate slot")
	CheckSinglePart("GateModelName",   "Gate model")
	CheckSinglePart("StartLineName",   "Start line")
	CheckSinglePart("StagingAreaName", "Staging area")
	CheckSinglePart("ExitSpawnName",   "Exit spawn")
	CheckSinglePart("FinishLineName",  "Finish line")

	if #track.GateSlotNames < track.MaxRacers then
		errors[#errors + 1] = string.format(
			"MaxRacers (%d) exceeds gate slot count (%d)",
			track.MaxRacers, #track.GateSlotNames)
	end

	if #track.CheckpointNames == 0 then
		errors[#errors + 1] = "No checkpoints defined"
	end

	return #errors == 0, errors
end

function TrackConfig.ValidateAllTracks()
	local results = {}
	for _, track in ipairs(TrackConfig.Tracks) do
		if track.Enabled ~= false then
			local success, errors = TrackConfig.ValidateTrack(track.Id)
			results[track.Id] = {
				Success     = success,
				Errors      = errors,
				DisplayName = track.DisplayName,
			}
		end
	end
	return results
end

local function ResolvePartList(trackId, nameListKey)
	local track = TrackConfig.GetTrack(trackId)
	if not track then return {} end

	local parts = {}
	for index, partName in ipairs(track[nameListKey]) do
		local part = Workspace:FindFirstChild(partName, true)
		if not part then
			warn("[TrackConfig] Part not found for " .. nameListKey .. " index " .. index .. ": " .. partName)
		end
		parts[index] = part
	end
	return parts
end

local function ResolveSinglePart(trackId, fieldKey)
	local track = TrackConfig.GetTrack(trackId)
	if not track or not track[fieldKey] then return nil end

	local partName = track[fieldKey]
	local part     = Workspace:FindFirstChild(partName, true)
	if not part then
		warn("[TrackConfig] Single part not found (" .. fieldKey .. "): " .. partName)
	end
	return part
end

function TrackConfig.ResolveCheckpoints(trackId)
	return ResolvePartList(trackId, "CheckpointNames")
end

function TrackConfig.ResolveGateSlots(trackId)
	return ResolvePartList(trackId, "GateSlotNames")
end

function TrackConfig.ResolveGateModel(trackId)
	return ResolveSinglePart(trackId, "GateModelName")
end

function TrackConfig.ResolveStartLine(trackId)
	return ResolveSinglePart(trackId, "StartLineName")
end

function TrackConfig.ResolveStagingArea(trackId)
	return ResolveSinglePart(trackId, "StagingAreaName")
end

function TrackConfig.ResolveExitSpawn(trackId)
	local part = ResolveSinglePart(trackId, "ExitSpawnName")
	if part then return part end
	return ResolveSinglePart(trackId, "StagingAreaName")
end

-- Optional per-track dedicated finish line. When a track sets FinishLineName,
-- the lap counts where that part is and CheckpointNames no longer needs its
-- last entry at the finish — checkpoints can cover every section freely.
function TrackConfig.ResolveFinishLine(trackId)
	return ResolveSinglePart(trackId, "FinishLineName")
end

TrackConfig.VERSION = "2.5"

return TrackConfig