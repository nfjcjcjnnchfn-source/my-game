--!strict

local players = game:GetService("Players")
local serverStorage = game:GetService("ServerStorage")
local replicatedStorage = game:GetService("ReplicatedStorage")

local shared = replicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")
local Types = require(modules:WaitForChild("Types"))
local VehicleRig = require(modules:WaitForChild("VehicleRig"))

type Rig = Types.Rig
type Listener = (Player, Rig) -> ()

local VehicleService = {}

VehicleService.defaultVehicleId = "GB140_Champion"

local templates = serverStorage:WaitForChild("Vehicles")
local configs = shared:WaitForChild("Configs"):WaitForChild("Vehicles")

local container: Instance? = nil
local active: { [Player]: Rig } = {}
local spawnedListeners: { Listener } = {}
local removedListeners: { Listener } = {}
local configCache: { [string]: any } = {}

local function notify(listeners: { Listener }, player: Player, rig: Rig)
	for _, listener in listeners do
		task.spawn(listener, player, rig)
	end
end

local function createDriveConstraints(root: BasePart): (VectorForce, Torque)
	local attachment = Instance.new("Attachment")
	attachment.Name = "DriveAttachment"
	attachment.Parent = root

	local force = Instance.new("VectorForce")
	force.Name = "DriveForce"
	force.Attachment0 = attachment
	force.ApplyAtCenterOfMass = true
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.Force = Vector3.zero
	force.Parent = root

	local torque = Instance.new("Torque")
	torque.Name = "DriveTorque"
	torque.Attachment0 = attachment
	torque.RelativeTo = Enum.ActuatorRelativeTo.World
	torque.Torque = Vector3.zero
	torque.Parent = root

	return force, torque
end

local function release(player: Player, rig: Rig)
	if active[player] ~= rig then
		return
	end
	active[player] = nil
	notify(removedListeners, player, rig)
	rig.model:Destroy()
end

function VehicleService.getConfig(vehicleId: string): any
	local cached = configCache[vehicleId]
	if cached then
		return cached
	end
	local module = configs:FindFirstChild(vehicleId)
	assert(module and module:IsA("ModuleScript"), `Unknown vehicle config: {vehicleId}`)
	local config = require(module) :: any
	configCache[vehicleId] = config
	return config
end

function VehicleService.hasVehicle(vehicleId: string): boolean
	local template = templates:FindFirstChild(vehicleId)
	return template ~= nil and template:IsA("Model") and configs:FindFirstChild(vehicleId) ~= nil
end

function VehicleService.getRig(player: Player): Rig?
	return active[player]
end

function VehicleService.getActive(): { [Player]: Rig }
	return active
end

function VehicleService.onSpawned(listener: Listener)
	table.insert(spawnedListeners, listener)
end

function VehicleService.onRemoved(listener: Listener)
	table.insert(removedListeners, listener)
end

function VehicleService.despawn(player: Player)
	local rig = active[player]
	if rig then
		release(player, rig)
	end
end

function VehicleService.spawn(player: Player, vehicleId: string, spawnCFrame: CFrame): Rig?
	VehicleService.despawn(player)

	if not VehicleService.hasVehicle(vehicleId) then
		warn(`[VehicleService] Unknown vehicle: {vehicleId}`)
		return nil
	end

	local model = (templates:FindFirstChild(vehicleId) :: Model):Clone()
	local rig = VehicleRig.find(model)
	if not rig then
		warn(`[VehicleService] Incomplete rig: {vehicleId}`)
		model:Destroy()
		return nil
	end

	local root = rig.root
	rig.driveForce, rig.driveTorque = createDriveConstraints(root)

	model.Name = `{vehicleId}_{player.UserId}`
	model:SetAttribute("VehicleId", vehicleId)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("TurretYaw", 0)
	model:SetAttribute("GunPitch", 0)
	model:PivotTo(spawnCFrame * root.CFrame:ToObjectSpace(model:GetPivot()))

	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	end)

	model.Parent = container
	pcall(function()
		model:AddPersistentPlayer(player)
	end)

	root.Anchored = false
	root:SetNetworkOwner(player)
	player.ReplicationFocus = root

	active[player] = rig

	root.AncestryChanged:Connect(function()
		if not root:IsDescendantOf(workspace) then
			release(player, rig)
		end
	end)

	notify(spawnedListeners, player, rig)
	return rig
end

function VehicleService.start()
	local folder = workspace:FindFirstChild("Vehicles")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Vehicles"
		folder.Parent = workspace
	end
	container = folder

	players.PlayerRemoving:Connect(VehicleService.despawn)
end

return VehicleService
