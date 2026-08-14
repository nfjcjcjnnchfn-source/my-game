local MessangingService = game:GetService("MessagingService")

return function(context, TIME, boosting_type, boost)
	if not TIME or TIME == "" then
		return "Error: Time cannot be empty."
	end

	if not boosting_type or boosting_type == "" then
		return "Error: Boosting type cannot be empty."
	end
	
	if not boost or boost == "" then
		return "Error: Boost cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end

	MessangingService:PublishAsync("StartGlobalNightEvent", {executor.Name, TIME, boosting_type, boost})

	return "success spawned global night event."
end