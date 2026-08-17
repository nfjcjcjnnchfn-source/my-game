local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local Tool = script.Parent
local Skill = Tool:WaitForChild("Skill")
local IdleAsset = Tool:WaitForChild("Idle")
local AttackAsset = Tool:WaitForChild("Attack")

local COOLDOWN = 2

local idle = nil
local attack = nil
local lastUse = 0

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

	if IdleAsset.AnimationId ~= "" then
		idle = animator:LoadAnimation(IdleAsset)
		idle.Priority = Enum.AnimationPriority.Idle
		idle.Looped = true
	end

	if AttackAsset.AnimationId ~= "" then
		attack = animator:LoadAnimation(AttackAsset)
		attack.Priority = Enum.AnimationPriority.Action2
		attack.Looped = false
	end

	return true
end

Tool.Equipped:Connect(function()
	if not load() then
		return
	end

	if idle then
		idle:Play(0.15)
	end
end)

Tool.Unequipped:Connect(function()
	if idle then
		idle:Stop(0.15)
	end

	if attack then
		attack:Stop(0.15)
	end
end)

Tool.Activated:Connect(function()
	local now = os.clock()
	if (now - lastUse) < COOLDOWN then
		return
	end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end

	lastUse = now

	Skill:FireServer()

	if not attack and not load() then
		return
	end

	if attack then
		attack:Play(0.1)
	end
end)