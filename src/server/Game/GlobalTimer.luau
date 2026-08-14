local timer = {};

timer.TimeUtilUpdate = os.time({year=2026, month=7, day=14, hour = 17, minute = 0, second = 0});

function timer:Init()
	local timer = workspace:WaitForChild("Update")
	if os.time() > self.TimeUtilUpdate then
		timer:Destroy()
		return
	end

	while os.time() < self.TimeUtilUpdate do
		local timeLeft = self.TimeUtilUpdate - os.time()
		local days = math.floor(timeLeft / 86400)
		local hours = math.floor((timeLeft % 86400) / 3600)
		local minutes = math.floor((timeLeft % 3600) / 60)
		local seconds = math.floor(timeLeft % 60)

		timer.BillboardGui.TextLabel.Text = string.format("F2P Update And Admin Abuse In: %d:%02d:%02d:%02d", days, hours, minutes, seconds)
		task.wait(1)
	end
	
	timer:Destroy()
end

return timer;