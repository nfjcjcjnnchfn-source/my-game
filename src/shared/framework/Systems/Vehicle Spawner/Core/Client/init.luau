local main = {}

local vehicleSpawnerUI = require(script.vehicleSpawnerUI)
local vehicleAdminUI = require(script.vehicleAdminUI)

-- || SYSTEM FUNCTIONS || --

function main.initializeAdminUI(framework, system)
	vehicleAdminUI.initialize(framework, system)
end

function main.initializeUI(framework, system)
	vehicleSpawnerUI.initialize(framework, system)
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(framework, system)
	local player = framework.useService("Players").LocalPlayer
	framework.checkUI(player, "vehicleSpawnerUI", system, main.initializeUI)
	framework.checkUI(player, "vehicleAdminUI", system, main.initializeAdminUI)
end

function main.initiate()
end

return main