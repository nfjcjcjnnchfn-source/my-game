local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local FireworkFireRemote = ReplicatedStorage:WaitForChild('Fire')
local FireworkTemplate = ReplicatedStorage:WaitForChild("FireworkTemplate")

local Debris = game:GetService("Debris")

-- Set default attribute so fireworks are enabled by default
if ReplicatedStorage:GetAttribute("FireworksEnabled") == nil then
	ReplicatedStorage:SetAttribute("FireworksEnabled", true)
end

--/Client Generation — creates all parts locally to bypass StreamingEnabled
FireworkFireRemote.OnClientEvent:Connect(function(startPos, middlePos, finishPos, FireworkLength, ColorPoints, ExplosionDetail, Color1, Color2)
	-- Skip if the player has disabled fireworks in settings
	if not ReplicatedStorage:GetAttribute("FireworksEnabled") then
		return
	end

	if not startPos or not middlePos or not finishPos then
		return
	end

	-- Clone the firework template from ReplicatedStorage (always available)
	local FireworkClone = FireworkTemplate:Clone()
	FireworkClone.Anchored = true
	FireworkClone.Position = startPos
	FireworkClone.Parent = workspace

	-- Set up trail and shine colors
	local Trail = FireworkClone:FindFirstChild("Trail")
	if Trail then
		Trail.Color = ColorSequence.new(ColorPoints)
	end
	local Attachment = FireworkClone:FindFirstChild("Attachment")
	if Attachment then
		local Shine = Attachment:FindFirstChild("Shine")
		if Shine then
			Shine.Enabled = true
			Shine.Color = ColorSequence.new(ColorPoints)
		end
	end

	local function lerp(Part0, Part1, Time)
		return Part0 * (1 - Time) + Part1 * Time
	end

	local function quad(p0, p1, p2, t)
		local l1 = lerp(p0, p1, t)
		local l2 = lerp(p1, p2, t)
		return lerp(l1, l2, t)
	end

	-- Create whistle sound for the ascent
	local WhistleSound = Instance.new("Sound")
	WhistleSound.SoundId = "rbxassetid://3634981288" -- Firework whistle
	WhistleSound.Looped = true
	WhistleSound.Volume = 0.1
	-- 3D distance fade: full volume within 100 studs, silent beyond 600 studs
	WhistleSound.RollOffMinDistance = 10
	WhistleSound.RollOffMaxDistance = 700
	WhistleSound.RollOffMode = Enum.RollOffMode.InverseTapered
	if Attachment then
		WhistleSound.Parent = Attachment
	end
	WhistleSound:Play()

	-- Create trail for firework
	local function CreatePath()
		for i = 1, FireworkLength do
			local t = i / 65
			local updated = quad(startPos, middlePos, finishPos, t)
			FireworkClone.Position = updated
			task.wait(.01)

			if i == FireworkLength then
				WhistleSound:Stop()
				if Attachment then
					local Effects = Attachment:FindFirstChild("SparksRelease")
					if Effects then
						task.wait(.05)
						Effects.Color = ColorSequence.new(ColorPoints)
						Effects:Emit(ExplosionDetail)
					end
					local Sound1 = Attachment:FindFirstChild("Firework")
					if Sound1 then
						-- 3D distance fade: full volume within 100 studs, silent beyond 800 studs
						Sound1.RollOffMinDistance = 10
						Sound1.RollOffMaxDistance = 800
						Sound1.RollOffMode = Enum.RollOffMode.InverseTapered
						Sound1:Play()
					end
				end
				Debris:AddItem(FireworkClone, 20)
			end
		end
	end

	CreatePath()
end)