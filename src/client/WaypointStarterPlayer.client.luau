local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local WaypointFolder = ReplicatedStorage:WaitForChild("Waypoint")

local setWaypoint = WaypointFolder:WaitForChild("SetWaypoint")
local teleportToWaypoint = WaypointFolder:WaitForChild("TeleportToWaypoint")
local showNotification = WaypointFolder:WaitForChild("ShowWaypointNotification")

local holdingU = false
local holdTime = 0

-- Listen for notification from server
showNotification.OnClientEvent:Connect(function()
	StarterGui:SetCore("SendNotification", {
		Title = "Waypoint Set",
		Text = "Press Y (keyboard) or D-Pad Right (controller) to teleport back.",
		Duration = 3
	})
end)

UIS.InputBegan:Connect(function(input, gpe)
	if gpe then return end

	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.U then
			holdingU = true
			local held = 0
			while holdingU and held < holdTime do
				task.wait(0.1)
				held += 0.1
			end
			if holdingU then
				setWaypoint:FireServer()
			end
		end

		if input.KeyCode == Enum.KeyCode.Y then
			teleportToWaypoint:FireServer()
		end
	elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
		if input.KeyCode == Enum.KeyCode.DPadLeft then
			setWaypoint:FireServer()
		elseif input.KeyCode == Enum.KeyCode.DPadRight then
			teleportToWaypoint:FireServer()
		end
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.U then
		holdingU = false
	end
end)
