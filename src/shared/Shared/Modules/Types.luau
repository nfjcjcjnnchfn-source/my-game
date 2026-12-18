export type Rig = {
	model: Model,
	vehicleId: string,
	root: BasePart,
	hull: BasePart,
	turret: BasePart,
	gun: BasePart,
	trackL: BasePart,
	trackR: BasePart,
	chassisL: BasePart,
	chassisR: BasePart,
	turretMotor: Motor6D,
	gunMotor: Motor6D,
	muzzle: Attachment?,
	driveForce: VectorForce?,
	driveTorque: Torque?,
}

export type TurretState = {
	yaw: number,
	pitch: number,
	locked: boolean?,
	yawSpeed: number,
	pitchSpeed: number,
	minPitch: number,
	maxPitch: number,
	traverseSpeed: number,
	elevationSpeed: number,
	arcLeft: number,
	arcRight: number,
	isLimited: boolean,
	turretToGunJoint: CFrame,
	muzzleOffset: CFrame,
	barrelLength: number,
	speed: number,
	maxRange: number,
}

return {}