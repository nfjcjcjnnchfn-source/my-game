local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Services = ServerScriptService:WaitForChild("Services")
local StageEffects = ServerStorage:WaitForChild("StageEffect")
local EquipAuraList = StageEffects:WaitForChild("Aura")

local DataManager = require(Services:WaitForChild("DataManager"))
local Resize = require(script:WaitForChild("Resize"))

return function(plr: Player)
	task.spawn(function()
		local plr_data = DataManager:GetPlayerData(plr)
		if plr_data then
			if not plr_data.Settings.AuraReveal then
				return
			end
			local char = plr.Character
			if char then
				local currentStage = plr_data.Equipments.CurrentStage
				local hum = char:FindFirstChild("Humanoid")
				if hum and hum.Health > 0 and currentStage > 0 then
					local CurrentAuraSettings = EquipAuraList:FindFirstChild(tostring(currentStage))
					if CurrentAuraSettings then
						local Arm_base = CurrentAuraSettings:FindFirstChild("Arm-Base")
						if Arm_base then
							local ScaleOffset = hum.BodyHeightScale.Value
							for _, itm in Arm_base:GetChildren() do
								if itm.Name == "ParticleEmitter" then
									local new = itm:Clone()
									local new_2 = new:Clone()
									new.Parent = char:WaitForChild("RightHand")
									new.Name = "HAND_AURA_EFFECT  "
									Resize(new, ScaleOffset)
									new_2.Parent = char:WaitForChild("LeftHand")
									new_2.Name = "HAND_AURA_EFFECT  "
									Resize(new_2, ScaleOffset)
								elseif itm.Name == "Left" or  itm.Name == "lefthand" then
									local new = itm:Clone()
									new.Parent = char:WaitForChild("LeftHand")
									new.Name = "HAND_AURA_EFFECT  "
									Resize(new, ScaleOffset)
								elseif itm.Name == "Right" or  itm.Name == "righthand" then
									local new = itm:Clone()
									new.Parent = char:WaitForChild("RightHand")
									new.Name = "HAND_AURA_EFFECT  "
									Resize(new, ScaleOffset)
								elseif itm.Name == "Hand" then
									local new = itm:Clone()
									new.Parent = char:WaitForChild("RightHand")
									new.Name = "HAND_AURA_EFFECT  "
									Resize(new, ScaleOffset)
									local new_2 = new:Clone()
									new_2.Parent = char:WaitForChild("LeftHand")
									new_2.Name = "HAND_AURA_EFFECT  "
									Resize(new_2, ScaleOffset)
								end
							end
						end
					end
				end
			end
		end
	end)
end