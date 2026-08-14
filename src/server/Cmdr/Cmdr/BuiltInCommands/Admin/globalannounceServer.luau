local MessagingService = game:GetService("MessagingService")

return function(context, text, color)
	if not text or text == "" then
		return "Error: Text cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end
	
	MessagingService:PublishAsync("GlobalAnnounce", {executor.Name, text, executor.UserId, {R = color.R, G = color.G, B = color.B}})

	return "Announcement sent globally."
end