local ServerScriptService = game:GetService("ServerScriptService")

local Spawners = workspace:WaitForChild("Spawners")
local Utils = ServerScriptService:WaitForChild("Utils")

local Title = require(Utils:WaitForChild("Title"))

return function(Plr : Player, Char : Model)
	Char:WaitForChild("Humanoid")
	Char:WaitForChild("HumanoidRootPart")
	Char:WaitForChild("Head")
	
	local RandSpawn = "SpawnPart" .. math.random(1, #Spawners:GetChildren())
	local SpawnPart = Spawners:WaitForChild(RandSpawn)

	Title:Create(Plr, Char)
	
	if not Char:GetAttribute("Transformation") then
		Char:PivotTo(SpawnPart.CFrame + Vector3.new(0, Char.Humanoid.HipHeight, 0))
	end
end