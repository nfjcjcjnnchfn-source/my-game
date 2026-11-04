local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local main = playerGui:WaitForChild("Main")

local panels = {}

local frames = {
	FMG = main:WaitForChild("FMG"),
	GSF = main:WaitForChild("GSF"),
	GSE = main:WaitForChild("GSE"),
	GBF = main:WaitForChild("GBF"),
	MSF = main:WaitForChild("MSF"),
}

local flagButton = main:WaitForChild("Flag")
local settingsButton = main:WaitForChild("Settings")
local mapButton = main:WaitForChild("Map")

panels.frames = frames

local function setButtons(visible)
	flagButton.Visible = visible
	settingsButton.Visible = visible
	mapButton.Visible = visible
end

function panels.open(name)
	for key, frame in pairs(frames) do
		frame.Visible = key == name
	end
	setButtons(false)
end

function panels.close(name)
	local frame = frames[name]
	if frame then
		frame.Visible = false
	end
	for _, other in pairs(frames) do
		if other.Visible then
			return
		end
	end
	setButtons(true)
end

return panels