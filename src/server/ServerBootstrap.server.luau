local services = script.Parent:WaitForChild("Services")

local startOrder = { "VoiceService", "VehicleService", "TurretService", "BallisticsService", "SpawnService" }

for _, name in startOrder do
	local service = require(services:WaitForChild(name)) :: any
	local success, failure = pcall(service.start)
	if not success then
		warn(`[ServerBootstrap] {name} failed to start: {failure}`)
	end
end