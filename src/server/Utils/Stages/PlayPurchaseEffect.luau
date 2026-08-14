local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

local StageEffects = ServerStorage:WaitForChild("StageEffect")
local BuyEffects = StageEffects:WaitForChild("Buy-Aura")

return function (plr : Player, StageId : number)
	local Aura = BuyEffects:FindFirstChild(StageId)
	if Aura then
		local PlrChar = plr.Character
		if PlrChar then
			local PlrChar_Hum = PlrChar:FindFirstChild("Humanoid")
			if PlrChar_Hum then
				if PlrChar_Hum.Health > 0 then
					local AuraClone = Aura:Clone()
					AuraClone.Parent = PlrChar.PrimaryPart
					AuraClone.Name = "PURCHASE_AURA_EFFECT"
					Debris:AddItem(AuraClone, 10)
					return true
				end
			end
		end
	end
	return false
end