local ServereStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

local RebornEffects = ServereStorage:WaitForChild("RebornAuras")

return function(char, rebornId)
	task.spawn(function()
		local RebornEffect = RebornEffects:FindFirstChild(rebornId)
		if RebornEffect then
			for _, cln in RebornEffect:GetChildren() do
				local cln2 = cln:Clone()
				cln2.Parent = char.HumanoidRootPart
				Debris:AddItem(cln2, 10)
			end
		end
	end)
end