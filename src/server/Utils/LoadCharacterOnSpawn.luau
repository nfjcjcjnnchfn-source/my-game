local ServerScriptService = game:GetService("ServerScriptService")

local Spawners = workspace:WaitForChild("Spawners")
local Utils = ServerScriptService:WaitForChild("Utils")

local Title = require(Utils:WaitForChild("Title"))

return function(Plr: Player, Char: Model)
	local Humanoid = Char:WaitForChild("Humanoid", 10)
	local Root = Char:WaitForChild("HumanoidRootPart", 10)
	Char:WaitForChild("Head", 10)

	if not Humanoid or not Root then
		warn("[LoadCharacterOnSpawn] Character is incomplete for " .. Plr.Name)
		return
	end

	Title:Create(Plr, Char)

	if Char:GetAttribute("Transformation") ~= nil then
		return
	end

	local SpawnList = Spawners:GetChildren()
	if #SpawnList == 0 then
		warn("[LoadCharacterOnSpawn] No spawn parts found")
		return
	end

	local SpawnPart = SpawnList[math.random(1, #SpawnList)]
	if not SpawnPart:IsA("BasePart") then
		warn("[LoadCharacterOnSpawn] Selected spawn is not a BasePart")
		return
	end

	Char:PivotTo(SpawnPart.CFrame + Vector3.new(0, Humanoid.HipHeight, 0))
end