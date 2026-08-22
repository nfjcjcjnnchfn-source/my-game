local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

local character, humanoid, humanoidRootPart, head

local enabled = false
local AngleX, AngleY = 0, 0
local TargetAngleX, TargetAngleY = 0, 0
local lastInteractionTime = 0

local Sensitivity = 0.6
local ControllerSensitivity = 2 
local MobileSensitivity = 0.5 
local Smoothness = 0.35
local HeadOffset = CFrame.new(0, 0.4, 0)
local followIntensity = 0.05 
local firstPersonFOV = 110

local MaxVerticalAngle = 80 
local MaxSeatHorizontalAngle = 80 
local MinZoomThirdPerson = 0 


local ReverseLookAngle = 130 

local hiddenAttachmentNames = {
	["HatAttachment"] = true,
	["HairAttachment"] = true,
	["FaceFrontAttachment"] = true,
	["FaceCenterAttachment"] = true,
}

local cachedHiddenParts = {}

local function rebuildHiddenParts()
	table.clear(cachedHiddenParts)
	if not character then return end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Accessory") then
			local shouldHide = false
			for _, att in ipairs(child:GetDescendants()) do
				if att:IsA("Attachment") and hiddenAttachmentNames[att.Name] then
					shouldHide = true; break
				end
			end
			if shouldHide then
				for _, part in ipairs(child:GetDescendants()) do
					if part:IsA("BasePart") then
						table.insert(cachedHiddenParts, part)
					end
				end
			end
		end
	end
end

local function resetRobloxCameraSystems()
	enabled = false
	player.CameraMinZoomDistance = MinZoomThirdPerson
	player.CameraMaxZoomDistance = 128
	player.CameraMode = Enum.CameraMode.Classic
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local function updateCharacterRefs(char)
	resetRobloxCameraSystems()
	character = char
	local h = char:WaitForChild("Humanoid")
	humanoid = h
	humanoidRootPart = char:WaitForChild("HumanoidRootPart")
	head = char:WaitForChild("Head")
	rebuildHiddenParts()
	char.DescendantAdded:Connect(function(inst)
		if inst:IsA("Accessory") or inst:IsA("Attachment") or inst:IsA("BasePart") then
			rebuildHiddenParts()
		end
	end)
	char.DescendantRemoving:Connect(function(inst)
		if inst:IsA("Accessory") or inst:IsA("Attachment") or inst:IsA("BasePart") then
			rebuildHiddenParts()
		end
	end)
	h.Died:Connect(function()
		resetRobloxCameraSystems()
		h.AutoRotate = true
	end)
end

if player.Character then updateCharacterRefs(player.Character) end
player.CharacterAdded:Connect(updateCharacterRefs)

local function setRobloxZoomLock(isLocked)
	if isLocked then
		player.CameraMinZoomDistance = 10
		player.CameraMaxZoomDistance = 10
	else
		player.CameraMinZoomDistance = MinZoomThirdPerson
		player.CameraMaxZoomDistance = 128
	end
end

local function updateCharacterVisibility(hide)
	if not character or not head then return end
	head.LocalTransparencyModifier = (hide and 1 or 0)
	for _, part in ipairs(cachedHiddenParts) do
		part.LocalTransparencyModifier = (hide and 1 or 0)
	end
end

local function getSeat()
	if humanoid and humanoid.SeatPart and (humanoid.SeatPart:IsA("VehicleSeat") or humanoid.SeatPart:IsA("Seat")) then
		return humanoid.SeatPart
	end
	return nil
end

local function toggleFirstPerson()
	enabled = not enabled
	if not enabled then
		resetRobloxCameraSystems()
		updateCharacterVisibility(false)
		if humanoid then humanoid.AutoRotate = true end
	else
		setRobloxZoomLock(true)
		if humanoid then humanoid.AutoRotate = false end
		if not UserInputService.TouchEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		end
		cam.CameraType = Enum.CameraType.Scriptable
		local look = cam.CFrame.LookVector
		TargetAngleY = math.deg(math.atan2(-look.X, -look.Z)) % 360
		AngleY = TargetAngleY
		AngleX, TargetAngleX = 0, 0
	end
end

-- TopbarPlus First Person Toggle
local firstPersonEvent = ReplicatedStorage:WaitForChild("ToggleFirstPerson")

firstPersonEvent.Event:Connect(function()
	toggleFirstPerson()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.X then
		local shiftPressed = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		if not shiftPressed then toggleFirstPerson() end
	end
end)

ContextActionService:BindActionAtPriority(
	"ToggleFirstPersonPov_Controller", 
	function(actionName, inputState)
		if inputState == Enum.UserInputState.Begin then toggleFirstPerson() end
		return Enum.ContextActionResult.Sink
	end, 
	false, 100000, Enum.KeyCode.ButtonL3
)

UserInputService.InputChanged:Connect(function(input, gameProcessed)
	if not enabled or gameProcessed or not character then return end
	local deltaX, deltaY, moved = 0, 0, false

	if input.UserInputType == Enum.UserInputType.MouseMovement then
		deltaX, deltaY, moved = input.Delta.Y * 0.24, input.Delta.X * 0.24, true
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		if input.Position.Magnitude > 0.15 then
			deltaX, deltaY, moved = -input.Position.Y * ControllerSensitivity, input.Position.X * ControllerSensitivity, true
		end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		deltaX, deltaY, moved = input.Delta.Y * 0.4, input.Delta.X * 0.4, true
	end

	if moved then
		lastInteractionTime = tick()
		TargetAngleX = math.clamp(TargetAngleX - deltaX, -MaxVerticalAngle, MaxVerticalAngle)

		local seat = getSeat()
		if seat then
			-- MANTENIAMO I TUOI LIMITI ORIGINALI IDENTICI
			local seatRot = math.deg(math.atan2(-seat.CFrame.LookVector.X, -seat.CFrame.LookVector.Z))
			local diff = (TargetAngleY - deltaY - seatRot + 180) % 360 - 180
			TargetAngleY = (seatRot + math.clamp(diff, -MaxSeatHorizontalAngle/2, MaxSeatHorizontalAngle/2)) % 360
		else
			TargetAngleY = (TargetAngleY - deltaY) % 360
		end
	end
end)

RunService:BindToRenderStep("FirstPersonCamera", Enum.RenderPriority.Camera.Value, function(dt)
	if not enabled or not character or not head or not humanoidRootPart then return end

	cam.FieldOfView = firstPersonFOV
	local now = tick()
	local interacting = (now - lastInteractionTime) < 0.1
	local seat = getSeat()

	if seat and seat:IsA("VehicleSeat") and not interacting then
		local velocity = seat.AssemblyLinearVelocity
		local speed = velocity.Magnitude

		if speed > 3 then
			local directionDot = seat.CFrame.LookVector:Dot(velocity.Unit)
			local seatRot = math.deg(math.atan2(-seat.CFrame.LookVector.X, -seat.CFrame.LookVector.Z))


			local followRot = seatRot


			if directionDot < -0.5 then
				followRot = (seatRot - ReverseLookAngle) % 360
			end


			local rotDiff = (followRot - TargetAngleY + 180) % 360 - 180
			local followFactor = 1 - math.pow(1 - followIntensity, dt * 60)
			TargetAngleY = (TargetAngleY + rotDiff * followFactor) % 360
		end
	end

	local lerpFactor = 1 - math.pow(1 - Smoothness, dt * 60)
	AngleX = AngleX + (TargetAngleX - AngleX) * lerpFactor
	local distY = (TargetAngleY - AngleY + 180) % 360 - 180
	AngleY = (AngleY + distY * lerpFactor) % 360

	cam.CFrame = CFrame.new(head.Position) * CFrame.Angles(0, math.rad(AngleY), 0) * CFrame.Angles(math.rad(AngleX), 0, 0) * HeadOffset

	updateCharacterVisibility(true)
end)

-- Character rotation on Stepped (before physics) to prevent jitter from fighting the physics engine
RunService.Stepped:Connect(function()
	if not enabled or not character or not humanoidRootPart then return end
	local seat = getSeat()
	if not seat then
		humanoidRootPart.CFrame = CFrame.new(humanoidRootPart.Position) * CFrame.Angles(0, math.rad(AngleY), 0)
	end
end)