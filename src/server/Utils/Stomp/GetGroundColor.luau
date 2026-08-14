local GetGroundColor = {}

function GetGroundColor.GetColor(Character)
	if not Character then return Color3.fromRGB(150, 150, 150) end

	local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
	if not HumanoidRootPart then return Color3.fromRGB(150, 150, 150) end

	local Humanoid = Character:FindFirstChild("Humanoid")
	if not Humanoid then return Color3.fromRGB(150, 150, 150) end

	local bodyHeightScale = Humanoid:FindFirstChild("BodyHeightScale")
	local playerScale = bodyHeightScale and bodyHeightScale.Value or 1

	local rootPos = HumanoidRootPart.Position

	local rightFootPosition = rootPos + Vector3.new(1.5 * playerScale, -2.5 * playerScale, 0)

	local origins = {
		rightFootPosition + Vector3.new(0, 1, 0),
		rightFootPosition + Vector3.new(0.5, 1, 0),
		rightFootPosition + Vector3.new(-0.5, 1, 0),
		rightFootPosition + Vector3.new(0, 1, 0.5),
		rightFootPosition + Vector3.new(0, 1, -0.5)
	}

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {Character}

	local hitParts = {}

	for _, origin in pairs(origins) do
		local result = workspace:Raycast(origin, Vector3.new(0, -5 * playerScale, 0), raycastParams)
		if result and result.Instance then
			local part = result.Instance
			if part:IsA("BasePart") then
				table.insert(hitParts, part)
			end
		end
	end

	if #hitParts > 0 then
		local colorSum = Vector3.new(0, 0, 0)
		local validColors = 0

		for _, part in pairs(hitParts) do
			local color = nil

			if part.Color then
				color = part.Color
			elseif part.BrickColor then
				color = part.BrickColor.Color
			end

			if color then
				colorSum = colorSum + Vector3.new(color.R, color.G, color.B)
				validColors = validColors + 1
			end
		end

		if validColors > 0 then
			local avgColor = colorSum / validColors
			return Color3.new(avgColor.X, avgColor.Y, avgColor.Z)
		end
	end

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		if baseplate.Color then
			return baseplate.Color
		end
	end

	return Color3.fromRGB(150, 150, 150)
end

return GetGroundColor