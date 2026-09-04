local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FireworkFireRemote = ReplicatedStorage:WaitForChild('Fire')

local FireworksModule = {}

function FireworksModule:CreateFireworkParams(fireworks)
	--/Variables
	local Start, Finish = fireworks:WaitForChild("Start"), fireworks:WaitForChild("Finish")

	---/Attributes
	local FireworkLength = script.Parent:GetAttribute("FireworkLength")
	local ExplosionDetail = script.Parent:GetAttribute("ExplosionDetail")

	local TrailOffsetYMin = script.Parent:GetAttribute("TrajectoryOffsetYMin")
	local TrailOffsetYMax = script.Parent:GetAttribute("TrajectoryOffsetYMax")

	local TrailOffsetXZMin = script.Parent:GetAttribute("TrajectoryOffsetXZMin")
	local TrailOffsetXZMax = script.Parent:GetAttribute("TrajectoryOffsetXZMax")

	--/Colorization (Red, White, Blue)
	local palette = {
		Color3.fromRGB(255, 0, 0),   -- Red
		Color3.fromRGB(255, 255, 255), -- White
		Color3.fromRGB(0, 0, 255),   -- Blue
	}
	local Color1 = palette[math.random(1, #palette)]
	local Color2 = palette[math.random(1, #palette)]

	local ColorPoints = {
		ColorSequenceKeypoint.new(0, Color1),
		ColorSequenceKeypoint.new(1, Color2)
	}

	-- Calculate trajectory entirely with Vector3 (no parts needed on server)
	local startPos = Start.Position
	local finishPos = Finish.Position
	local Dst = math.abs((finishPos - startPos).Magnitude)
	local middlePos = CFrame.new(startPos, finishPos) * CFrame.new(0, 0, -Dst/2)
	middlePos = middlePos.Position + Vector3.new(
		math.random(TrailOffsetXZMin, TrailOffsetXZMax),
		math.random(TrailOffsetYMin, TrailOffsetYMax),
		math.random(TrailOffsetXZMin, TrailOffsetXZMax)
	)

	--/ Send only data (no parts) — client creates everything locally
	--/ This bypasses StreamingEnabled entirely
	FireworkFireRemote:FireAllClients(startPos, middlePos, finishPos, FireworkLength, ColorPoints, ExplosionDetail, Color1, Color2)
end

return FireworksModule
