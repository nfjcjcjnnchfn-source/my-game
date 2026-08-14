local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

return function()
	local Saved_cameraZoomMax = LocalPlayer.CameraMaxZoomDistance
	local Saved_cameraZoomMin = LocalPlayer.CameraMinZoomDistance

	LocalPlayer.CameraMaxZoomDistance = 40
	LocalPlayer.CameraMinZoomDistance = 40

	local current_camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if not humanoidRootPart or not humanoid then
		return
	end

	local startPosition = humanoidRootPart.Position
	local startHeight = startPosition.Y

	local startTime = tick()
	local duration = 10
	local startCFrame = current_camera.CFrame
	local radius = 40
	local maxHeight = 30 

	humanoidRootPart.Anchored = true

	local cameraScript = LocalPlayer.PlayerScripts:FindFirstChild("CameraScript")
	if cameraScript then
		cameraScript.Disabled = true
	end

	local originalGravity = workspace.Gravity
	workspace.Gravity = 0

	local connection

	connection = RunService.RenderStepped:Connect(function()
		local elapsed = tick() - startTime
		local progress = math.min(elapsed / duration, 1)

		local easedProgress = 1 - (1 - progress) * (1 - progress)

		local angle = easedProgress * 2 * math.pi

		local heightOffset = maxHeight * easedProgress
		local newY = startHeight + heightOffset

		local newPosition = Vector3.new(startPosition.X, newY, startPosition.Z)
		humanoidRootPart.Position = newPosition

		local offset = Vector3.new(
			math.sin(angle) * radius,
			5 + heightOffset * 0.3,
			math.cos(angle) * radius
		)

		local targetPosition = humanoidRootPart.Position + offset
		local targetCFrame = CFrame.lookAt(targetPosition, humanoidRootPart.Position)

		current_camera.CFrame = targetCFrame

		if progress >= 1 then
			connection:Disconnect()

			workspace.Gravity = originalGravity

			humanoidRootPart.Anchored = false

			if cameraScript then
				cameraScript.Disabled = false
			end

			LocalPlayer.CameraMaxZoomDistance = Saved_cameraZoomMax
			LocalPlayer.CameraMinZoomDistance = Saved_cameraZoomMin

			current_camera.CFrame = startCFrame

			local fallTween = game:GetService("TweenService"):Create(
				humanoidRootPart,
				TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Position = startPosition}
			)
			fallTween:Play()
		end
	end)
end