local players = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = players.LocalPlayer
local playerScripts = script.Parent :: Instance
local controllers = playerScripts:WaitForChild("Controllers")
local shared = replicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")
local vehicleConfigs = shared:WaitForChild("Configs"):WaitForChild("Vehicles")

local vehicleRig = require(modules:WaitForChild("VehicleRig"))
local inputController = require(controllers:WaitForChild("InputController"))
local cameraController = require(controllers:WaitForChild("CameraController"))
local turretController = require(controllers:WaitForChild("TurretController"))
local driveController = require(controllers:WaitForChild("DriveController"))

local shotController = require(controllers:WaitForChild("ShotController"))

local currentModel: Model? = nil

local function disableDefaultControls()
	local playerModule = playerScripts:WaitForChild("PlayerModule", 10)
	if playerModule and playerModule:IsA("ModuleScript") then
		pcall(function()
			(require(playerModule) :: any):GetControls():Disable()
		end)
	end
end

local function detach()
	currentModel = nil
	shotController.detach()
	driveController.detach()
	turretController.detach()
	cameraController.detach()
end

local function attach(model: Model)
	if model:GetAttribute("OwnerUserId") ~= localPlayer.UserId or currentModel == model then
		return
	end
	currentModel = model

	local rig = vehicleRig.await(model, 15)
	if not rig or currentModel ~= model then
		return
	end

	local configModule = vehicleConfigs:WaitForChild(rig.vehicleId, 10)
	if not configModule or not configModule:IsA("ModuleScript") then
		warn(`[ClientBootstrap] Missing config: {rig.vehicleId}`)
		return
	end

	local config = require(configModule) :: any
	if currentModel ~= model or not model:IsDescendantOf(workspace) then return end
	cameraController.attach(rig)
	turretController.attach(rig, config)
	driveController.attach(rig, config)
	shotController.attach(rig, config)
end

local vehicles = workspace:WaitForChild("Vehicles")

inputController.start()
cameraController.start(inputController)
turretController.start(vehicles)
driveController.start(inputController)
shotController.start(vehicles, inputController)

vehicles.ChildAdded:Connect(function(child)
	if child:IsA("Model") then
		task.spawn(attach, child)
	end
end)

vehicles.ChildRemoved:Connect(function(child)
	if child == currentModel then
		detach()
	end
end)

for _, child in vehicles:GetChildren() do
	if child:IsA("Model") then
		task.spawn(attach, child)
	end
end

task.spawn(disableDefaultControls)