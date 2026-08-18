local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill", 20)
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local COOLDOWN = 2
local TURN_TIME = 0.18
local EQUIP_GUARD = 0.2

local ARM_PITCH = 8
local ARM_YAW = 0
local ARM_ROLL = 0

local ARM_CFRAME = CFrame.fromOrientation(math.rad(ARM_PITCH), math.rad(ARM_YAW), math.rad(ARM_ROLL))
local RENDER_NAME = "PoseidonArm"

local animator = nil
local idle = nil
local attack = nil
local lastUse = 0
local equipTime = 0
local equipped = false
local attacking = false
local turnConnection = nil
local turnRestore = nil

local function getAsset(name)
	local asset = Tool:FindFirstChild(name)
	if asset and asset:IsA("Animation") and asset.AnimationId ~= "" then
		return asset
	end
	return nil
end

local function getShoulder(char)
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if torso then
		local motor = torso:FindFirstChild("RightShoulder") or torso:FindFirstChild("Right Shoulder")
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end

	for _, item in ipairs(char:GetDescendants()) do
		if item:IsA("Motor6D") and (item.Name == "RightShoulder" or item.Name == "Right Shoulder") then
			return item
		end
	end

	return nil
end

local function stopTracks(fade)
	if idle then
		idle:Stop(fade)
	end
	if attack then
		attack:Stop(fade)
	end
end

local function load()
	local char = LocalPlayer.Character
	if not char then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return false
	end
	local current = hum:FindFirstChildOfClass("Animator")
	if not current then
		return false
	end
	if current ~= animator then
		animator = current
		idle = nil
		attack = nil
	end
	if not idle then
		local asset = getAsset("Idle")
		if asset then
			idle = animator:LoadAnimation(asset)
			idle.Priority = Enum.AnimationPriority.Action
			idle.Looped = true
		end
	end
	if not attack then
		local asset = getAsset("Attack")
		if asset then
			attack = animator:LoadAnimation(asset)
			attack.Priority = Enum.AnimationPriority.Action2
			attack.Looped = false
		end
	end
	return true
end

local function stopTurn()
	if turnConnection then
		turnConnection:Disconnect()
		turnConnection = nil
	end
	if turnRestore then
		local hum = turnRestore.hum
		if hum and hum.Parent then
			hum.AutoRotate = turnRestore.autoRotate
		end
		turnRestore = nil
	end
end

local function getDirection(root)
	local hit = Mouse.Hit
	if hit then
		local flat = Vector3.new(hit.Position.X - root.Position.X, 0, hit.Position.Z - root.Position.Z)
		local magnitude = flat.Magnitude
		if magnitude == magnitude and magnitude > 0.05 and magnitude < math.huge then
			return flat.Unit
		end
	end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude > 0.05 then
		return look.Unit
	end
	return Vector3.new(0, 0, -1)
end

local function turnTo(direction)
	local char = LocalPlayer.Character
	if not char then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	stopTurn()
	turnRestore = { hum = hum, autoRotate = hum.AutoRotate }
	hum.AutoRotate = false
	local start = root.CFrame
	local goal = CFrame.lookAt(root.Position, root.Position + direction)
	local elapsed = 0
	turnConnection = RunService.RenderStepped:Connect(function(dt)
		if not equipped or LocalPlayer.Character ~= char or not root.Parent or not hum.Parent then
			stopTurn()
			return
		end
		elapsed += dt
		local alpha = math.clamp(elapsed / TURN_TIME, 0, 1)
		root.CFrame = start:Lerp(goal, alpha)
		if alpha >= 1 then
			stopTurn()
		end
	end)
end

RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Character.Value + 1, function()
	if not equipped or attacking then
		return
	end
	local char = LocalPlayer.Character
	if not char or Tool.Parent ~= char then
		return
	end
	local shoulder = getShoulder(char)
	if shoulder then
		shoulder.Transform = ARM_CFRAME
	end
end)

Tool.Equipped:Connect(function()
	equipped = true
	attacking = false
	equipTime = os.clock()
	if load() and idle then
		idle:Play(0.2)
	end
end)

Tool.Unequipped:Connect(function()
	equipped = false
	attacking = false
	stopTurn()
	stopTracks(0.1)
end)

Tool.AncestryChanged:Connect(function()
	if not Tool:IsDescendantOf(game) then
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end
end)

LocalPlayer.CharacterAdded:Connect(function()
	stopTurn()
	animator = nil
	idle = nil
	attack = nil
	attacking = false
	if equipped then
		task.defer(function()
			if equipped and load() and idle then
				idle:Play(0.2)
			end
		end)
	end
end)

Tool.Activated:Connect(function()
	if not equipped or not Skill then
		return
	end
	local char = LocalPlayer.Character
	if not char or Tool.Parent ~= char then
		return
	end
	local now = os.clock()
	if now - equipTime < EQUIP_GUARD then
		return
	end
	if now - lastUse < COOLDOWN then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not root then
		return
	end
	lastUse = now
	local direction = getDirection(root)
	turnTo(direction)
	Skill:FireServer(direction)
	if load() and attack then
		attacking = true
		if idle then
			idle:Stop(0.1)
		end
		attack:Play(0.1)
		attack.Stopped:Once(function()
			attacking = false
			if equipped and idle then
				idle:Play(0.2)
			end
		end)
	end
end)