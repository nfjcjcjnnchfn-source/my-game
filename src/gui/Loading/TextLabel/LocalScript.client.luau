local label = script.Parent


local BASE_TEXT = "Loading"
local STEP_DELAY = 0.25
local MAX_DOTS = 3

local dots = 0
local running = true

task.spawn(function()
	while running do
		label.Text = BASE_TEXT .. string.rep(".", dots)
		dots = (dots + 1) % (MAX_DOTS + 1)
		task.wait(STEP_DELAY)
	end
end)


label.Destroying:Connect(function()
	running = false
end)