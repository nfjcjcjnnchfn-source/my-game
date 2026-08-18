local ServerScriptService = game:GetService("ServerScriptService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")

local CombatGear = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("Tools"):WaitForChild("CombatGear"))

local SWORD_SCALE = 2.85
local SWORD_DROP = 0.95
local SWORD_FORWARD = 3.35
local SHIELD_SCALE = 0.88
local SHIELD_DROP = 0
local SHIELD_FORWARD = 0

CombatGear.Bind({
	tool = Tool,
	skill = Skill,
	gearName = "HerculesGear",
	sourceNames = { "HerculesGear" },
	profile = "Hercules",
	cooldown = 2,
	equipGuard = 0.2,
	legacyWelds = { "HandleWeld", "ShieldWeld", "HerculesHandleWeld", "HerculesShieldWeld" },
	gear = {
		Handle = {
			Limbs = { "LeftHand", "Left Arm" },
			Pos = Vector3.new(0.094611, 0.282957, -2.278030),
			Rot = Vector3.new(-1.443607, 0.014205, -0.000198),
			Scale = SWORD_SCALE,
			Drop = SWORD_DROP,
			Forward = SWORD_FORWARD,
		},
		Shield = {
			Limbs = { "RightLowerArm", "Right Arm" },
			Pos = Vector3.new(0.107041, -0.502095, -0.138165),
			Rot = Vector3.new(-0.202924, -1.591757, -1.919388),
			Scale = SHIELD_SCALE,
			Drop = SHIELD_DROP,
			Forward = SHIELD_FORWARD,
		},
	},
})