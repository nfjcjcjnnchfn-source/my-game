local ServerScriptService = game:GetService("ServerScriptService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")

local CombatGear = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("Tools"):WaitForChild("CombatGear"))

local HANDLE_SCALE = 4.2
local HANDLE_DROP = 1.45
local HANDLE_FORWARD = 0.35
local HANDLE_POS = Vector3.new(0.094611, 0.282957, 2.278030)
local HANDLE_ROT = Vector3.new(2.45, 0.014205, -0.000198)

CombatGear.Bind({
	tool = Tool,
	skill = Skill,
	gearName = "PoseidonGear",
	sourceNames = { "PoseidonGear" },
	profile = "Poseidon",
	cooldown = 2,
	equipGuard = 0.2,
	legacyWelds = { "PoseidonHandleWeld", "HandleWeld", "RightGrip" },
	gear = {
		Handle = {
			Limbs = { "RightHand", "Right Arm" },
			Pos = HANDLE_POS,
			Rot = HANDLE_ROT,
			Scale = HANDLE_SCALE,
			Drop = HANDLE_DROP,
			Forward = HANDLE_FORWARD,
		},
	},
})