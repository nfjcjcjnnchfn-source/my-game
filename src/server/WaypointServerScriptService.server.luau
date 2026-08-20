local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WaypointFolder = ReplicatedStorage:WaitForChild("Waypoint")

local setWaypoint = WaypointFolder:WaitForChild("SetWaypoint")
local teleportToWaypoint = WaypointFolder:WaitForChild("TeleportToWaypoint")
local showNotification = WaypointFolder:WaitForChild("ShowWaypointNotification")

local waypoints = {}

setWaypoint.OnServerEvent:Connect(function(player)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	local vehicle = nil

	-- Find A-Chassis vehicle player is seated in
	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model.PrimaryPart then
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("VehicleSeat") and part.Occupant and part.Occupant.Parent == char then
					vehicle = model
					break
				end
			end
		end
		if vehicle then break end
	end

	-- Save full CFrame, either vehicle’s PrimaryPart or player's HumanoidRootPart
	local cf
	if vehicle and vehicle.PrimaryPart then
		cf = vehicle.PrimaryPart.CFrame
	else
		cf = char.HumanoidRootPart.CFrame
	end

	waypoints[player.UserId] = {
		cframe = cf,
		vehicle = vehicle
	}

	showNotification:FireClient(player)
end)

teleportToWaypoint.OnServerEvent:Connect(function(player)
	local data = waypoints[player.UserId]
	if not data then return end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end

	-- Update vehicle reference at teleport time
	local vehicle = nil

	-- Look for vehicle player is currently seated in (ignore stored vehicle)
	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model.PrimaryPart then
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("VehicleSeat") and part.Occupant and part.Occupant.Parent == char then
					vehicle = model
					break
				end
			end
		end
		if vehicle then break end
	end

	local targetCFrame = data.cframe * CFrame.new(0, 5, 0) -- lift 5 studs up to avoid ground clipping

	if vehicle and vehicle.PrimaryPart then
		local runScript = vehicle:FindFirstChild("Run")
		if runScript and runScript:IsA("Script") then
			runScript.Disabled = true
		end

		vehicle:PivotTo(targetCFrame)

		for _, part in ipairs(vehicle:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end

		task.delay(0.1, function()
			for _, part in ipairs(vehicle:GetDescendants()) do
				if part:IsA("BasePart") then
					part.AssemblyLinearVelocity = Vector3.zero
					part.AssemblyAngularVelocity = Vector3.zero
				end
			end
			if runScript then
				runScript.Disabled = false
			end
		end)
	else
		char:SetPrimaryPartCFrame(targetCFrame)
	end
end)
