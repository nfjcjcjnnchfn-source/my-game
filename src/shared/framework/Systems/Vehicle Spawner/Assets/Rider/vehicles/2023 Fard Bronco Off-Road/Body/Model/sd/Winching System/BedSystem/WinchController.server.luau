wait(0.2)

local winchBase = script.Parent
local winchPart = winchBase:WaitForChild("WinchPart")
local bedWeldPart = winchBase:WaitForChild("BedWeldPart")

local WeldParts = {} -- Store all attached bikes

-- Weld all parts of the model to a single base part
local function weldModelParts(model, basePart)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= basePart then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = basePart
			weld.Part1 = part
			weld.Parent = part
			part.Anchored = false
		end
	end
end

-- Create a weld between the bike and the winch
local function WeldToWinch(part, winch, name)
	local weld = Instance.new("Weld")
	weld.Part0 = part
	weld.Part1 = winch
	local CJ = CFrame.new(part.Position)
	weld.C0 = part.CFrame:Inverse() * CJ
	weld.C1 = winch.CFrame:Inverse() * CJ
	weld.Parent = winch
	if name then weld.Name = name end
	return weld
end

winchBase.WinchEvent.OnServerEvent:Connect(function(player, var)
	if var == "Attach" then
		-- find the nearest "Body" model to the winch
		local closestModel
		local closestDist = math.huge

		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Model") and obj.Name == "Body" then
				local basePart = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
				if basePart then
					local dist = (basePart.Position - winchPart.Position).Magnitude
					if dist < closestDist then
						closestDist = dist
						closestModel = obj
					end
				end
			end
		end

		if not closestModel then
			warn("No Body found nearby to attach to")
			return
		end

		if #WeldParts >= 4 then
			warn("Maximum attached bikes reached!")
			return
		end

		local basePart = closestModel.PrimaryPart or closestModel:FindFirstChildWhichIsA("BasePart")
		if not basePart then
			warn("Blocked: Body has no PrimaryPart or base part")
			return
		end

		-- Weld the bike together
		weldModelParts(closestModel, basePart)

		-- Weld bike to winch
		local weld = WeldToWinch(basePart, winchPart, "Weld_" .. closestModel.Name .. "_" .. tostring(#WeldParts + 1))

		table.insert(WeldParts, {
			Model = closestModel,
			Part = basePart,
			MainPart = basePart,
			Weld = weld,
		})

		print("Attached bike:", closestModel.Name)
	end

	-- Detach / Release
	if var == "Detach" or var == "Release" then
		for _, data in pairs(WeldParts) do
			if data.Weld and data.Weld.Parent then
				data.Weld:Destroy()
			end
		end
		WeldParts = {}
		print("All bikes detached")
	end
end)
