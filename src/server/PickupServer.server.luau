-- ServerScript (ServerScriptService)

local remote = game.ReplicatedStorage:WaitForChild("PickupTool")

local SOUND_ID = "rbxassetid://9126096555"
local PICKUP_DISTANCE = 15

local function disableTouchPickup(tool)
	if tool:IsA("Tool") then
		tool.CanBeDropped = true

		local handle = tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			handle.CanTouch = false
		end
	end
end

for _, obj in ipairs(workspace:GetDescendants()) do
	if obj:IsA("Tool") then
		disableTouchPickup(obj)
	end
end

workspace.DescendantAdded:Connect(function(obj)
	if obj:IsA("Tool") then
		task.wait()
		disableTouchPickup(obj)
	end
end)

remote.OnServerEvent:Connect(function(player, tool)
	if not tool then return end
	if not tool:IsA("Tool") then return end
	if tool.Parent ~= workspace then return end

	local char = player.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local handle = tool:FindFirstChild("Handle")
	if not handle then return end

	local dist = (hrp.Position - handle.Position).Magnitude
	if dist > PICKUP_DISTANCE then return end

	tool.Parent = player.Backpack

	local sound = Instance.new("Sound")
	sound.SoundId = SOUND_ID
	sound.Volume = 1
	sound.Parent = player:WaitForChild("PlayerGui")
	sound:Play()

	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end)