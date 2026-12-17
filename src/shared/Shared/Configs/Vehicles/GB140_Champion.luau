local function deepFreeze<T>(value: T): T
	if type(value) == "table" and not table.isfrozen(value) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

return deepFreeze({
	id = "GB140_Champion",
	displayName = "Champion",
	nation = "uk",
	tier = 11,
	vehicleClass = "heavyTank",
	role = "heavyUniversal",
	isReward = true,
	crew = { "commander", "driver", "gunner", "loader" },
	modules = {
		gun = "152 mm QF Mk. N5T",
		turret = "Champion",
		engine = "Unit 2983F",
		radio = "SR C42",
		suspension = "Champion",
	},
	firepower = {
		reloadTime = 17,
		rateOfFire = 3.53,
		damagePerMinute = 2294,
		aimTime = 2.3,
		dispersion = 0.38,
		ammoCapacity = 38,
		defaultShell = "apfsds",
		recoil = 1.65,
		apfsds = {
			id = "apfsds",
			speed = 1360,
			penetration = 332,
			damage = 650,
			minDamage = 230,
			maxDamage = 1070,
			range = 1250,
		},
		shells = {
			{ id = "apcr", name = "Mk. 59", damage = 650, penetration = 268 },
			{ id = "heat", name = "Mk. 57", damage = 650, penetration = 330 },
			{ id = "he", name = "Mk. 34", damage = 950, penetration = 152 },
		},
	},
	gunHandling = {
		minElevation = -10,
		maxElevation = 12,
		elevationSpeed = 20,
		turretTraverseSpeed = 34,
		turretArcLeft = 180,
		turretArcRight = 180,
	},
	mobility = {
		mass = 75,
		enginePower = 1570,
		specificPower = 20.93,
		maxForwardSpeed = 40,
		maxReverseSpeed = 18,
		hullTraverseSpeed = 44,
	},
	chassis = {
		wheelsPerSide = 7,
		wheelSpan = 0.85,
		rayHeight = 1.5,
		droop = 1,
		sag = 0.5,
		dampingRatio = 0.65,
	},
	survivability = {
		health = 2700,
		hullArmor = { front = 195, side = 90, rear = 51 },
		turretArmor = { front = 300, side = 106, rear = 76 },
		suspensionRepairTime = 12.03,
	},
	observation = {
		viewRange = 410,
		signalRange = 750,
	},
	abilities = { "coolantTank" },
})