local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Utils = ServerScriptService:WaitForChild("Utils")
local GetPlrSize = require(Utils:WaitForChild("GetPlrSize"))
local Title = require(Utils:WaitForChild("Title"))

return function(plr : Player, CurrentPower : number)
	if not plr.Character or not plr.Character:FindFirstChild("Humanoid")
	or plr.Character.Humanoid.Health <= 0 then return end
	local PlrScalProp = GetPlrSize(plr, CurrentPower)
	for id, val in PlrScalProp do
		local Tween = TweenService:Create(plr.Character.Humanoid:WaitForChild(id, 3), TweenInfo.new(
			0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut
			), {
				Value = val
			})
		Tween:Play()
	end
	Title:Update(plr, plr.Character, PlrScalProp.HeadScale)
	return true
end