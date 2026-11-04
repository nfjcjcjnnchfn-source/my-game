local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ReplicatedStorage:WaitForChild("UIModules")
local imageButton = require(modules:WaitForChild("imageButton"))
local panels = require(modules:WaitForChild("panels"))

imageButton.bind(script.Parent, {
	onClick = function()
		panels.open("GSF")
	end,
})