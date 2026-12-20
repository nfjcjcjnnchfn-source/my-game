return {
	StatsFolderName = "PlayerData",
	SoundId = "rbxassetid://124934430745275",
	LoadingSeconds = 3.5,

	Defaults = { mainName = "BillboardGui", previewName = "Preview", tpName = "Tp" },

	Portals = {
		{ id = "ToWorld2",     guiPartName = "PortalMain", targetName = "World2Part",     hasRequirements = true },
		{ id = "BackToWorld1", guiPartName = "World2Back", targetName = "World2PartBack", hasRequirements = false },
	},

	UI = {
		screenName = "Main",
		frameName = "Teleport",
		lockedColor   = Color3.fromRGB(57, 104, 162),
		unlockedColor = Color3.fromRGB(76, 138, 218),
	},

	-- unlock = nil -> всегда открыт, вид кнопки НЕ меняется
	Worlds = {
		{ id = "World1", buttonName = "World1", targetName = "World2PartBack", fPart = "World1F", unlock = nil },
		{ id = "World2", buttonName = "World2", targetName = "World2Part",     fPart = "World2F", unlock = "ToWorld2", lockName = "Lock2" },
	},
}