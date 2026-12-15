--!strict

local Types = require(script.Parent:WaitForChild("Types"))

type Rig = Types.Rig

local VehicleRig = {}

local partNames = { "RootPart", "Hull", "Turret", "Gun", "TrackL", "TrackR", "ChassisL", "ChassisR" }

local function getChild(parent: Instance, name: string, timeout: number?): Instance?
	if timeout then
		return parent:WaitForChild(name, timeout)
	end
	return parent:FindFirstChild(name)
end

local function build(model: Model, timeout: number?): Rig?
	local parts: { [string]: BasePart } = {}
	for _, name in partNames do
		local child = getChild(model, name, timeout)
		if not child or not child:IsA("BasePart") then
			return nil
		end
		parts[name] = child
	end

	local turretMotor = getChild(parts.Hull, "TurretMotor", timeout)
	local gunMotor = getChild(parts.Turret, "GunMotor", timeout)
	if not turretMotor or not turretMotor:IsA("Motor6D") or not gunMotor or not gunMotor:IsA("Motor6D") then
		return nil
	end

	local root = parts.RootPart
	local vehicleId = model:GetAttribute("VehicleId")

	return {
		model = model,
		vehicleId = if type(vehicleId) == "string" then vehicleId else model.Name,
		root = root,
		hull = parts.Hull,
		turret = parts.Turret,
		gun = parts.Gun,
		trackL = parts.TrackL,
		trackR = parts.TrackR,
		chassisL = parts.ChassisL,
		chassisR = parts.ChassisR,
		turretMotor = turretMotor,
		gunMotor = gunMotor,
		muzzle = parts.Gun:FindFirstChild("HP_gunFire") :: Attachment?,
		driveForce = getChild(root, "DriveForce", if timeout then math.min(timeout, 5) else nil) :: VectorForce?,
		driveTorque = getChild(root, "DriveTorque", if timeout then math.min(timeout, 5) else nil) :: Torque?,
	}
end

function VehicleRig.find(model: Model): Rig?
	return build(model, nil)
end

function VehicleRig.await(model: Model, timeout: number?): Rig?
	return build(model, timeout or 10)
end

return table.freeze(VehicleRig)
