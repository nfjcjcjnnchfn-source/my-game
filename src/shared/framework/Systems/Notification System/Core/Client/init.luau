local main = {}

local notificationUI = require(script.notificationUI)

-- || SYSTEM FUNCTIONS || --

function main.initializeUI(framework, system, player, title, description, duration, color)
	notificationUI.initialize(framework, system, player, title, description, duration, color)
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(framework, system)
	local notificationEvent = framework.find(system.Events, "notification")
	notificationEvent.OnClientEvent:Connect(function(player, title, description, duration, color)
		main.initializeUI(framework, system, player, title, description, duration, color, system)
	end)
end

function main.initiate()
end

return main