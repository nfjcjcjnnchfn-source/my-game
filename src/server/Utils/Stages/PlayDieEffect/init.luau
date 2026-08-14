local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Services = ServerScriptService:WaitForChild("Services")
local StageEffects = ServerStorage:WaitForChild("StageEffect")
local Die_Aura_Effects = StageEffects:WaitForChild("Die-Aura")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")

local DataManager = require(Services:WaitForChild("DataManager"))
local AplyPartTexture = require(script:WaitForChild("AplyPartTexture"))

return function (died_plr: Player)
	task.spawn(function()
		local char = died_plr.Character
		local DmgedBy = char:GetAttribute("DmgedBy")
		local CurrentStage = 0
		local KillerData = nil
		local Killer = nil

		if DmgedBy then
			Killer = Players:GetPlayerByUserId(DmgedBy)
			KillerData = DataManager:GetPlayerData(Killer)
			CurrentStage = KillerData.Equipments.CurrentStage
		else
			KillerData = DataManager:GetPlayerData(died_plr)
			CurrentStage = KillerData.Equipments.CurrentStage
		end

		if CurrentStage <= 0 then
			return
		end

		local CurrentEffect = Die_Aura_Effects:FindFirstChild(tostring(CurrentStage))
		if CurrentEffect then
			for _, pt in char:GetDescendants() do
				if pt:IsA("BasePart") then
					AplyPartTexture(pt, CurrentEffect.Value)
					pt.Anchored = true
				end
			end
		end

		local KillEffect = CurrentEffect:FindFirstChild("Kill_Effect")

		if KillEffect then
			local new_kill_effect = KillEffect:Clone()
			new_kill_effect.Parent = char.PrimaryPart

			local size_boost = char.Humanoid.BodyHeightScale.Value
			local original_size = new_kill_effect.Size

			local scaled_keypoints = table.create(#original_size.Keypoints)
			for i, kp in ipairs(original_size.Keypoints) do
				scaled_keypoints[i] = NumberSequenceKeypoint.new(
					kp.Time,
					kp.Value * size_boost,
					kp.Envelope * size_boost
				)
			end

			new_kill_effect.Size = NumberSequence.new(scaled_keypoints)
		end
		local KillSound = LocalSoundStorage:FindFirstChild(string.format("Rebirth-%d_Killing_Sound", CurrentStage))
		if KillSound then
			local new_kill_sound = KillSound:Clone()
			new_kill_sound.Parent = char.PrimaryPart
			new_kill_sound:Play()
		end
	end)
end