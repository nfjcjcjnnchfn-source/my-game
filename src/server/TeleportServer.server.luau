local players = game:GetService("Players")
local replicatedstorage = game:GetService("ReplicatedStorage")

local teleportfolder = workspace:WaitForChild("Teleport")
local teleportrequest = replicatedstorage:FindFirstChild("TeleportRequest")

if not teleportrequest then
	teleportrequest = Instance.new("RemoteFunction")
	teleportrequest.Name = "TeleportRequest"
	teleportrequest.Parent = replicatedstorage
end

local lastrequest = setmetatable({}, {__mode = "k"})
local requestdelay = 0.5

local function getdestination(partname)
	if typeof(partname) ~= "string" or partname == "" or #partname > 64 then
		return nil
	end

	local destination = teleportfolder:FindFirstChild(partname, true)
	if not destination or not destination:IsA("BasePart") or not destination:IsDescendantOf(teleportfolder) then
		return nil
	end

	return destination
end

local function teleport(player, partname)
	local now = os.clock()
	local previous = lastrequest[player]

	if previous and now - previous < requestdelay then
		return false
	end

	lastrequest[player] = now

	local destination = getdestination(partname)
	if not destination then
		return false
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootpart = character and character:FindFirstChild("HumanoidRootPart")

	if not character or not humanoid or not rootpart or humanoid.Health <= 0 then
		return false
	end

	local height = math.max(destination.Size.Y * 0.5 + 4, 6)
	local target = destination.CFrame * CFrame.new(0, height, 0)

	humanoid.Sit = false
	character:PivotTo(target)

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end

	return true
end

teleportrequest.OnServerInvoke = teleport

players.PlayerRemoving:Connect(function(player)
	lastrequest[player] = nil
end)