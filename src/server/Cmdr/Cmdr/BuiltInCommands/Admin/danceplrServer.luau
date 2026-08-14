local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminAbuseEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("AdminAbuse")

return function(context, dancer: Player, id: number, time: number)
	if not dancer or dancer == "" then
		return "Error: dancer cannot be empty."
	end

	if not id or id == "" then
		return "Error: id cannot be empty."
	end

	if not time or time == "" then
		return "Error: time cannot be empty."
	end

	local executor = context.Executor
	if not executor then
		return "Error: No executor found."
	end

	AdminAbuseEvents:WaitForChild("StartDance"):FireClient(dancer, id, time)

	return string.format("success started dance for %s", dancer.Name)
end