--!strict

local players = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = players.LocalPlayer
local playerScripts = script.Parent :: Instance
local controllers = playerScripts:WaitForChild("Controllers")
local shared = replicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")
local vehicleConfigs = shared:WaitForChild("Configs"):WaitForChild("Vehicles")

local VehicleRig = require(modules:WaitForChild("VehicleRig"))
local InputController = require(controllers:WaitForChild("InputController"))
local CameraController = require(controllers:WaitForChild("CameraController"))
local TurretController = require(controllers:WaitForChild("TurretController"))
local DriveController = require(controllers:WaitForChild("DriveController"))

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
	DriveController.detach()
	TurretController.detach()
	CameraController.detach()
end

local function attach(model: Model)
	if model:GetAttribute("OwnerUserId") ~= localPlayer.UserId or currentModel == model then
		return
	end
	currentModel = model

	local rig = VehicleRig.await(model, 15)
	if not rig or currentModel ~= model then
		return
	end

	local configModule = vehicleConfigs:WaitForChild(rig.vehicleId, 10)
	if not configModule or not configModule:IsA("ModuleScript") then
		warn(`[ClientBootstrap] Missing config: {rig.vehicleId}`)
		return
	end

	local config = require(configModule) :: any
	CameraController.attach(rig)
	TurretController.attach(rig, config)
	DriveController.attach(rig, config)
end

local vehicles = workspace:WaitForChild("Vehicles")

InputController.start()
CameraController.start(InputController)
TurretController.start(vehicles)
DriveController.start(InputController)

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
