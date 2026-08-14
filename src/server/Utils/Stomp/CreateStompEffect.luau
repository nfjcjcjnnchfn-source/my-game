local GetGroundColor = require(script.Parent:WaitForChild("GetGroundColor"))

local CreateStompEffect = {}

local function CreateRandomPart(position, color, size, playerScale)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Size = Vector3.new(size, size * 0.2, size)

	if math.random() > 0.5 then
		part.Shape = Enum.PartType.Ball
	else
		part.Shape = Enum.PartType.Block
	end

	part.Orientation = Vector3.new(
		math.random(-180, 180),
		math.random(-180, 180),
		math.random(-180, 180)
	)

	part.Position = position
	part.Parent = workspace

	return part
end

function CreateStompEffect.Create(Character)
	task.spawn(function()
		if not Character then return end

		local Humanoid = Character:FindFirstChild("Humanoid")
		if not Humanoid then return end

		local bodyHeightScale = Humanoid:FindFirstChild("BodyHeightScale")
		local playerScale = bodyHeightScale and bodyHeightScale.Value or 1

		local groundColor = GetGroundColor.GetColor(Character)

		local r = math.round(groundColor.R * 255)
		local g = math.round(groundColor.G * 255)
		local b = math.round(groundColor.B * 255)

		local humanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart then return end

		local footPosition = humanoidRootPart.Position - Vector3.new(0, 2 * playerScale, 0)

		local baseSize = 1.5 * playerScale
		local partCount = 10

		for i = 1, partCount do
			local size = baseSize * math.random(30, 80) / 100

			local part = CreateRandomPart(footPosition, groundColor, size, playerScale)

			local angle = math.random() * 2 * math.pi
			local radius = math.random(2, 6) * playerScale
			local heightOffset = math.random(-1, 4) * playerScale

			local targetPosition = footPosition + Vector3.new(
				math.cos(angle) * radius,
				heightOffset,
				math.sin(angle) * radius
			)

			local startPosition = footPosition + Vector3.new(
				math.random(-1, 1) * playerScale,
				math.random(-0.5, 0.5) * playerScale,
				math.random(-1, 1) * playerScale
			)
			part.Position = startPosition

			local lifetime = math.random(30, 80) / 100

			task.spawn(function()
				local startTime = tick()
				local duration = lifetime
				local startPos = startPosition
				local endPos = targetPosition

				while tick() - startTime < duration do
					local alpha = (tick() - startTime) / duration
					local eased = 1 - (1 - alpha) * (1 - alpha)

					part.Position = startPos:Lerp(endPos, eased)

					part.Transparency = alpha * 0.9

					part.Orientation = part.Orientation + Vector3.new(
						math.random(-10, 10),
						math.random(-10, 10),
						math.random(-10, 10)
					)

					task.wait(0.02)
				end

				part:Destroy()
			end)

			task.wait(0.02)
		end

		for i = 1, 5 do
			local size = baseSize * math.random(10, 25) / 100
			local part = CreateRandomPart(footPosition, groundColor, size, playerScale)

			local angle = math.random() * 2 * math.pi
			local radius = math.random(1, 3) * playerScale

			part.Position = footPosition + Vector3.new(
				math.cos(angle) * radius,
				math.random(-0.5, 1) * playerScale,
				math.sin(angle) * radius
			)

			part.Transparency = math.random(30, 60) / 100

			task.delay(math.random(20, 40) / 100, function()
				part:Destroy()
			end)
		end
	end)
end

return CreateStompEffect