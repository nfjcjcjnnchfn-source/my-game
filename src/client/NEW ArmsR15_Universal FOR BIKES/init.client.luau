local runService = game:GetService("RunService")
local player = game.Players.LocalPlayer
local solveIK = require(script:WaitForChild("SolveIK"))

local char, torso, hum
local rs, re, rw, ls, le, lw
local RS_C0_CACHE, RE_C0_CACHE, RW_C0_CACHE
local LS_C0_CACHE, LE_C0_CACHE, LW_C0_CACHE
local R_UPPER_LEN, R_LOWER_LEN, L_UPPER_LEN, L_LOWER_LEN

local throttleLerp, offsetLerp = 0, 0

local lowerTorso, rightLowerLeg, leftLowerLeg
local rightHip, rightKnee, rightAnkle
local leftHip, leftKnee, leftAnkle
local rightHipCache, rightKneeCache, rightAnkleCache
local leftHipCache, leftKneeCache, leftAnkleCache
local rightLegUpperLen, rightLegLowerLen
local leftLegUpperLen, leftLegLowerLen

local pegNameRight, pegNameLeft = "Peg_R", "Peg_L"
local kneePoleRight, kneePoleLeft = 0.18, -0.18
local seatedWeight, standingWeight = 1, 0.6
local weightResponse = 9
local legOutSteer, legOutSpeed = 0.35, 8
local landingCompression, landingRecovery, landingImpactScale = 0.9, 6, 1 / 55

local rightLegWeight, leftLegWeight = 0, 0
local compression, fallSpeed = 0, 0
local wasInAir = false

local function resetLegs()
	if rightHip and rightHipCache then
		rightHip.C0, rightKnee.C0, rightAnkle.C0 = rightHipCache, rightKneeCache, rightAnkleCache
		leftHip.C0, leftKnee.C0, leftAnkle.C0 = leftHipCache, leftKneeCache, leftAnkleCache
	end
	rightLegWeight, leftLegWeight = 0, 0
	compression, fallSpeed = 0, 0
	wasInAir = false
end

-- Funzione per pulire i giunti e riportarli allo stato normale
local function resetJoints()
	if rs and RS_C0_CACHE then
		rs.C0, re.C0, rw.C0 = RS_C0_CACHE, RE_C0_CACHE, RW_C0_CACHE
		ls.C0, le.C0, lw.C0 = LS_C0_CACHE, LE_C0_CACHE, LW_C0_CACHE
		throttleLerp, offsetLerp = 0, 0
	end
	resetLegs()
end

local function setupCharacter(newChar)
	if not newChar then return end
	char = newChar
	torso = char:WaitForChild("UpperTorso", 10)
	hum = char:WaitForChild("Humanoid", 10)

	if not torso or not hum then return end

	local function getMotor(name)
		for _, v in ipairs(char:GetDescendants()) do
			if v:IsA("Motor6D") and v.Name == name then
				return v
			end
		end
		return nil
	end

	-- Aspetta un istante per caricare i motori correttamente
	task.wait(0.1)

	rs = getMotor("RightShoulder")
	re = getMotor("RightElbow")
	rw = getMotor("RightWrist")
	ls = getMotor("LeftShoulder")
	le = getMotor("LeftElbow")
	lw = getMotor("LeftWrist")

	if rs and re and rw and ls and le and lw then
		RS_C0_CACHE, RE_C0_CACHE, RW_C0_CACHE = rs.C0, re.C0, rw.C0
		LS_C0_CACHE, LE_C0_CACHE, LW_C0_CACHE = ls.C0, le.C0, lw.C0

		R_UPPER_LEN = math.abs(rs.C1.Y) + math.abs(re.C0.Y)
		R_LOWER_LEN = math.abs(re.C1.Y) + math.abs(rw.C0.Y) + math.abs(rw.C1.Y)
		L_UPPER_LEN = math.abs(ls.C1.Y) + math.abs(le.C0.Y)
		L_LOWER_LEN = math.abs(le.C1.Y) + math.abs(lw.C0.Y) + math.abs(lw.C1.Y)
	end

	lowerTorso = char:WaitForChild("LowerTorso", 10)
	rightLowerLeg = char:WaitForChild("RightLowerLeg", 10)
	leftLowerLeg = char:WaitForChild("LeftLowerLeg", 10)

	rightHip = getMotor("RightHip")
	rightKnee = getMotor("RightKnee")
	rightAnkle = getMotor("RightAnkle")
	leftHip = getMotor("LeftHip")
	leftKnee = getMotor("LeftKnee")
	leftAnkle = getMotor("LeftAnkle")

	rightLegWeight, leftLegWeight = 0, 0
	compression, fallSpeed = 0, 0
	wasInAir = false

	if lowerTorso and rightLowerLeg and leftLowerLeg and rightHip and rightKnee and rightAnkle and leftHip and leftKnee and leftAnkle then
		rightHipCache, rightKneeCache, rightAnkleCache = rightHip.C0, rightKnee.C0, rightAnkle.C0
		leftHipCache, leftKneeCache, leftAnkleCache = leftHip.C0, leftKnee.C0, leftAnkle.C0

		rightLegUpperLen = math.abs(rightHip.C1.Y) + math.abs(rightKnee.C0.Y)
		rightLegLowerLen = math.abs(rightKnee.C1.Y) + math.abs(rightAnkle.C0.Y) + math.abs(rightAnkle.C1.Y)
		leftLegUpperLen = math.abs(leftHip.C1.Y) + math.abs(leftKnee.C0.Y)
		leftLegLowerLen = math.abs(leftKnee.C1.Y) + math.abs(leftAnkle.C0.Y) + math.abs(leftAnkle.C1.Y)
	else
		rightHipCache, leftHipCache = nil, nil
	end
end

local function resolvePeg(seat, pegName)
	local peg = seat.Parent:FindFirstChild(pegName, true)
	if peg and peg:IsA("BasePart") then
		return peg.CFrame
	end

	local override = seat:GetAttribute(pegName)
	if typeof(override) ~= "Vector3" then
		override = seat.Parent:GetAttribute(pegName)
	end

	if typeof(override) == "Vector3" then
		return seat.CFrame * CFrame.new(override)
	end

	return nil
end

local function solveLeg(hip, knee, ankle, hipCache, kneeCache, ankleCache, lowerLeg, upperLen, lowerLen, pegCF, pole, weight, hardLock)
	local originCF = lowerTorso.CFrame * hipCache
	local targetPos = pegCF.Position

	if compression > 0.001 then
		local toHip = originCF.Position - targetPos
		local distance = toHip.Magnitude
		if distance > 0.01 then
			targetPos += toHip / distance * compression
		end
	end

	local plane, hipAngle, kneeAngle = solveIK(originCF, targetPos, upperLen, lowerLen, pole)
	if not plane then return end

	hip.C0 = hipCache:Lerp(lowerTorso.CFrame:ToObjectSpace(plane) * CFrame.Angles(hipAngle, 0, 0), weight)
	knee.C0 = kneeCache:Lerp(kneeCache * CFrame.Angles(kneeAngle, 0, 0), weight)

	if hardLock then
		ankle.C0 = ankleCache:Lerp(lowerLeg.CFrame:ToObjectSpace(pegCF), weight)
	else
		ankle.C0 = ankleCache
	end
end

local function updateLegs(seat, deltaTime)
	if not lowerTorso or not rightHipCache then return end

	if hum:GetState() == Enum.HumanoidStateType.Physics then
		resetLegs()
		return
	end

	local sitting = hum:GetAttribute("bikeSitting")
	if sitting == nil then
		sitting = true
	end
	local inAir = hum:GetAttribute("bikeInAir") == true

	if inAir then
		fallSpeed = math.abs(seat.AssemblyLinearVelocity.Y)
	elseif wasInAir then
		compression = math.clamp(fallSpeed * landingImpactScale, 0, 1) * landingCompression
		fallSpeed = 0
	end
	wasInAir = inAir
	compression += (0 - compression) * math.clamp(deltaTime * landingRecovery, 0, 1)

	local rightPeg, leftPeg = resolvePeg(seat, pegNameRight), resolvePeg(seat, pegNameLeft)
	if not rightPeg and not leftPeg then
		if rightLegWeight > 0 or leftLegWeight > 0 then
			resetLegs()
		end
		return
	end

	local base = if inAir then 0 elseif sitting then seatedWeight else standingWeight
	local rightTarget, leftTarget = if rightPeg then base else 0, if leftPeg then base else 0
	local steer = seat.Steer

	if seat.AssemblyLinearVelocity.Magnitude > legOutSpeed then
		if steer > legOutSteer then
			rightTarget = 0
		elseif steer < -legOutSteer then
			leftTarget = 0
		end
	end

	local alpha = math.clamp(deltaTime * weightResponse, 0, 1)
	rightLegWeight += (rightTarget - rightLegWeight) * alpha
	leftLegWeight += (leftTarget - leftLegWeight) * alpha

	if rightPeg and rightLegWeight > 0.001 then
		solveLeg(rightHip, rightKnee, rightAnkle, rightHipCache, rightKneeCache, rightAnkleCache, rightLowerLeg, rightLegUpperLen, rightLegLowerLen, rightPeg, kneePoleRight, rightLegWeight, sitting)
	elseif rightHip.C0 ~= rightHipCache then
		rightHip.C0, rightKnee.C0, rightAnkle.C0 = rightHipCache, rightKneeCache, rightAnkleCache
	end

	if leftPeg and leftLegWeight > 0.001 then
		solveLeg(leftHip, leftKnee, leftAnkle, leftHipCache, leftKneeCache, leftAnkleCache, leftLowerLeg, leftLegUpperLen, leftLegLowerLen, leftPeg, kneePoleLeft, leftLegWeight, sitting)
	elseif leftHip.C0 ~= leftHipCache then
		leftHip.C0, leftKnee.C0, leftAnkle.C0 = leftHipCache, leftKneeCache, leftAnkleCache
	end
end


if player.Character then setupCharacter(player.Character) end
player.CharacterAdded:Connect(setupCharacter)

runService.Heartbeat:Connect(function(deltaTime)
	if not hum or not torso or not rs or not R_UPPER_LEN or hum.Health <= 0 then return end 

	local seat = hum.SeatPart
	if not seat or not seat:IsA("VehicleSeat") then
		if rs.C0 ~= RS_C0_CACHE then
			resetJoints()
		elseif rightLegWeight > 0 or leftLegWeight > 0 then
			resetLegs()
		end
		return 
	end

	updateLegs(seat, deltaTime)

	-- Only get goals if they exist
	local gR = seat.Parent:FindFirstChild("Goal_R", true)
	local gL = seat.Parent:FindFirstChild("Goal_L", true)

	-- Early exit if no goals exist
	if not gR and not gL then
		if rs.C0 ~= RS_C0_CACHE then
			resetJoints()
		end
		return
	end

	local isThrottling = seat.Throttle > 0
	throttleLerp = throttleLerp + ((isThrottling and math.rad(25) or 0) - throttleLerp) * 0.15
	offsetLerp = offsetLerp + ((isThrottling and 0.204 or 0) - offsetLerp) * 0.15

	local ELBOW_ANGLE = 0.5 

	if gR then
		local goalPos = (gR.CFrame * CFrame.new(-offsetLerp, 0, 0)).Position
		local sWorld = torso.CFrame * RS_C0_CACHE
		local plane, sAngle, eAngle = solveIK(sWorld, goalPos, R_UPPER_LEN, R_LOWER_LEN, ELBOW_ANGLE)

		if plane then
			rs.C0 = torso.CFrame:ToObjectSpace(plane) * CFrame.Angles(sAngle, math.rad(25), 0)
			re.C0 = RE_C0_CACHE * CFrame.Angles(eAngle, 0, 0)
			rw.C0 = char.RightLowerArm.CFrame:ToObjectSpace(gR.CFrame * CFrame.new(-offsetLerp, 0, 0)) * CFrame.Angles(0, 0, throttleLerp)
		end
	end

	if gL then
		local sWorld = torso.CFrame * LS_C0_CACHE
		local plane, sAngle, eAngle = solveIK(sWorld, gL.Position, L_UPPER_LEN, L_LOWER_LEN, -ELBOW_ANGLE)

		if plane then
			ls.C0 = torso.CFrame:ToObjectSpace(plane) * CFrame.Angles(sAngle, math.rad(-25), 0)
			le.C0 = LE_C0_CACHE * CFrame.Angles(eAngle, 0, 0)
			lw.C0 = char.LeftLowerArm.CFrame:ToObjectSpace(gL.CFrame)
		end
	end
end)

-- Only apply Transform resets when IK is active (goal exists)
runService.Stepped:Connect(function()
	if hum and hum.SeatPart and hum.Health > 0 and rs then
		local seat = hum.SeatPart

		if rightHipCache and (rightLegWeight > 0.001 or leftLegWeight > 0.001) then
			local sitting = hum:GetAttribute("bikeSitting")
			if sitting == nil then
				sitting = true
			end

			if rightLegWeight > 0.001 then
				rightHip.Transform, rightKnee.Transform = CFrame.identity, CFrame.identity
				if sitting then
					rightAnkle.Transform = CFrame.identity
				end
			end

			if leftLegWeight > 0.001 then
				leftHip.Transform, leftKnee.Transform = CFrame.identity, CFrame.identity
				if sitting then
					leftAnkle.Transform = CFrame.identity
				end
			end
		end

		local gR = seat.Parent:FindFirstChild("Goal_R", true)
		local gL = seat.Parent:FindFirstChild("Goal_L", true)
		if not gR and not gL then return end

		local joints = {rs, re, rw, ls, le, lw}
		for _, j in ipairs(joints) do 
			if j and j:IsA("Motor6D") then 
				j.Transform = CFrame.new() 
			end 
		end
	end
end)
