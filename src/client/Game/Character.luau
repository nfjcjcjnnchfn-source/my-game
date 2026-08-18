local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Character = {}

local LocalPlayer = Players.LocalPlayer
local TransformFolder = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

local HOLD_TIME = 0.6
local WAIT_TIME = 3
local BIND_NAME = "TransformCameraHold"

local Connections = {}
local LastCFrame = nil
local LastRootPosition = nil
local Holding = false
local Frozen = false
local HoldUntil = 0
local HoldRotation = nil
local HoldOffset = nil

local function GetRoot(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
end

local function StopHold()
	if not Holding then return end
	Holding = false
	pcall(function()
		RunService:UnbindFromRenderStep(BIND_NAME)
	end)
end

local function Track()
	if Holding or Frozen then return end

	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then return end

	local root = GetRoot(LocalPlayer.Character)
	if not root then return end

	LastCFrame = camera.CFrame
	LastRootPosition = root.Position
end

local function StartHold()
	local camera = workspace.CurrentCamera
	if not camera or not LastCFrame or not LastRootPosition then return end

	HoldRotation = LastCFrame - LastCFrame.Position
	HoldOffset = LastCFrame.Position - LastRootPosition
	HoldUntil = os.clock() + HOLD_TIME

	local root = GetRoot(LocalPlayer.Character)
	if root then
		camera.CFrame = CFrame.new(root.Position + HoldOffset) * HoldRotation
		camera.Focus = CFrame.new(root.Position)
	end

	if Holding then return end
	Holding = true

	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		local currentRoot = GetRoot(LocalPlayer.Character)

		if not cam or os.clock() >= HoldUntil then
			StopHold()
			Frozen = false
			return
		end

		if not currentRoot then
			return
		end

		cam.CFrame = CFrame.new(currentRoot.Position + HoldOffset) * HoldRotation
		cam.Focus = CFrame.new(currentRoot.Position)
	end)
end

local function Snapshot()
	local camera = workspace.CurrentCamera
	local root = GetRoot(LocalPlayer.Character)

	if not camera or not root then
		return
	end

	LastCFrame = camera.CFrame
	LastRootPosition = root.Position
	Frozen = true

	StartHold()
end

local function OnTransform()
	local deadline = os.clock() + WAIT_TIME
	local char = LocalPlayer.Character

	while (not char or not char.Parent or not GetRoot(char)) and os.clock() < deadline do
		task.wait()
		char = LocalPlayer.Character
	end

	if not char or not char.Parent then
		Frozen = false
		StopHold()
		return
	end

	local humanoid = char:WaitForChild("Humanoid", WAIT_TIME)
	if not humanoid then
		Frozen = false
		StopHold()
		return
	end

	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraSubject = humanoid
		camera.CameraType = Enum.CameraType.Custom
	end

	if not LastCFrame then
		Frozen = false
		return
	end

	HoldUntil = os.clock() + HOLD_TIME
	StartHold()

	task.delay(HOLD_TIME + 0.05, function()
		Frozen = false
	end)
end

function Character.Init()
	Character.Stop()

	table.insert(Connections, RunService.RenderStepped:Connect(Track))

	table.insert(Connections, Event.OnClientEvent:Connect(function(f)
		if f == 0 then
			Snapshot()
			return
		end

		if f ~= 1 then return end
		task.spawn(OnTransform)
	end))

	table.insert(Connections, LocalPlayer.CharacterAdded:Connect(function()
		if Frozen then return end
		StopHold()
		LastCFrame = nil
		LastRootPosition = nil
	end))
end

function Character.Stop()
	StopHold()
	Frozen = false

	for _, connection in ipairs(Connections) do
		if connection.Connected then
			connection:Disconnect()
		end
	end

	table.clear(Connections)
end

return Character