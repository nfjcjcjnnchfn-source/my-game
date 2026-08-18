local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")

local COOLDOWN = 2
local TURN_TIME = 0.18
local EQUIP_GUARD = 0.25

local IdleAsset = Tool:FindFirstChild("Idle")
local AttackAsset = Tool:FindFirstChild("Attack")

local idle = nil
local attack = nil
local lastUse = 0
local equipTime = 0
local equipped = false
local turnConnection = nil
local turnRestore = nil

local function load()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")

	if not animator then
		return false
	end

	if idle then
		idle:Stop(0.1)
		idle = nil
	end

	if attack then
		attack:Stop(0.1)
		attack = nil
	end

	IdleAsset = IdleAsset or Tool:FindFirstChild("Idle")
	AttackAsset = AttackAsset or Tool:FindFirstChild("Attack")

	if IdleAsset and IdleAsset:IsA("Animation") and IdleAsset.AnimationId ~= "" then
		idle = animator:LoadAnimation(IdleAsset)
		idle.Priority = Enum.AnimationPriority.Idle
		idle.Looped = true
	end

	if AttackAsset and AttackAsset:IsA("Animation") and AttackAsset.AnimationId ~= "" then
		attack = animator:LoadAnimation(AttackAsset)
		attack.Priority = Enum.AnimationPriority.Action2
		attack.Looped = false
	end

	return true
end

local function stopTurn()
	if turnConnection then
		turnConnection:Disconnect()
		turnConnection = nil
	end

	if turnRestore then
		turnRestore()
		turnRestore = nil
	end
end

local function getDirection(root: BasePart): Vector3
	local target = Mouse.Hit and Mouse.Hit.Position or nil
	local flat = nil

	if target then
		flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	end

	if not flat or flat.Magnitude ~= flat.Magnitude or flat.Magnitude < 0.001 then
		local look = root.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end

	if flat.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end

	return flat.Unit
end

local function turnTo(direction: Vector3)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if not hum or not root or not root:IsA("BasePart") then
		return
	end

	stopTurn()

	local autoRotate = hum.AutoRotate
	hum.AutoRotate = false

	turnRestore = function()
		if hum and hum.Parent then
			hum.AutoRotate = autoRotate
		end
	end

	local startRotation = root.CFrame - root.CFrame.Position
	local goalRotation = CFrame.lookAt(Vector3.zero, direction)
	local elapsed = 0

	turnConnection = RunService.RenderStepped:Connect(function(dt)
		local currentChar = LocalPlayer.Character
		local currentRoot = currentChar and currentChar:FindFirstChild("HumanoidRootPart")

		if not currentRoot or currentRoot ~= root or not root.Parent then
			stopTurn()
			return
		end

		elapsed += dt
		local alpha = math.clamp(elapsed / TURN_TIME, 0, 1)
		local rotation = startRotation:Lerp(goalRotation, alpha)

		root.CFrame = CFrame.new(root.CFrame.Position) * rotation

		if alpha >= 1 then
			stopTurn()
		end
	end)
end

Tool.Equipped:Connect(function()
	equipped = true
	equipTime = os.clock()
	lastUse = os.clock()

	if not load() then
		return
	end

	if attack then
		attack:Stop(0)
	end

	if idle then
		idle:Play(0.15)
	end
end)

Tool.Unequipped:Connect(function()
	equipped = false
	stopTurn()

	if idle then
		idle:Stop(0.15)
	end

	if attack then
		attack:Stop(0.15)
	end
end)

Tool.Activated:Connect(function()
	if not equipped then
		return
	end

	local now = os.clock()
	if (now - equipTime) < EQUIP_GUARD then
		return
	end
	if (now - lastUse) < COOLDOWN then
		return
	end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end

	lastUse = now

	local direction = getDirection(root)

	turnTo(direction)
	Skill:FireServer(direction)

	if not attack and not load() then
		return
	end

	if attack then
		attack:Play(0.1)
	end
end)