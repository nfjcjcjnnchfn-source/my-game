local modules = script.Parent:WaitForChild("GameInterface")
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local function launch(name, parent)
	task.spawn(function()
		local ok, reason = pcall(function()
			local start = require(modules:WaitForChild(name))
			if name == "Music" then start.start() else start(parent) end
		end)
		if not ok then warn(name, reason) end
	end)
end
player.CameraMaxZoomDistance = 65
player.CameraMinZoomDistance = 0.5
for _, name in ipairs({"Music", "Sky", "Statistics", "Pads", "Portals"}) do launch(name) end
local main = gui:WaitForChild("Main")
main.ResetOnSpawn = false
for _, name in ipairs({"Menu", "Navigation", "Volume", "Settings"}) do launch(name, main) end
local shop = main:WaitForChild("Shop")
launch("Categories", shop)
local node = shop
for _, name in ipairs({"Group", "Main", "Info", "UIStroke", "UIGradient"}) do
	node = node:WaitForChild(name, 6)
	if not node then return end
end
local animate = require(modules:WaitForChild("Gradients"))
animate(node)
