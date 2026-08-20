local module = {
	
	MaterialGainLevels = { -- How fast the vehicle gets dirty on each material
		["Grass"] = 2;
		["Ground"] = 4;
		["Mud"] = 4;
	};
	
	MaterialDirtColors = { -- Color of the dirt texture of each material
		["Grass"] = Color3.fromRGB(140, 123, 102);
		["Ground"] = Color3.fromRGB(188, 164, 137);
		["Mud"] = Color3.fromRGB(250, 255, 231);
	};
	
	DirtinessGainRate = 60; -- how fast your vehicle gets dirty in general
	
	CarWashWashRate = 2; -- how fast your vehicle gets cleaned in the washpart
	
	WashToolName = "Scrubber"; -- Name of the tool to wash your car
	WashToolWashRate = 1; -- how fast your vehicle gets cleaned with the tool
}

return module
