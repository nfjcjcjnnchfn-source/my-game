local runService = game:GetService("RunService")
local player = game.Players.LocalPlayer
local solveIK = require(script:WaitForChild("SolveIK"))

local char, torso, hum
local rs, re, rw, ls, le, lw
local RS_C0_CACHE, RE_C0_CACHE, RW_C0_CACHE
local LS_C0_CACHE, LE_C0_CACHE, LW_C0_CACHE
local R_UPPER_LEN, R_LOWER_LEN, L_UPPER_LEN, L_LOWER_LEN

local throttleLerp, offsetLerp = 0, 0

-- Funzione per pulire i giunti e riportarli allo stato normale
local function resetJoints()
	if rs and RS_C0_CACHE then
		rs.C0, re.C0, rw.C0 = RS_C0_CACHE, RE_C0_CACHE, RW_C0_CACHE
		ls.C0, le.C0, lw.C0 = LS_C0_CACHE, LE_C0_CACHE, LW_C0_CACHE
		throttleLerp, offsetLerp = 0, 0
	end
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
end


if player.Character then setupCharacter(player.Character) end
player.CharacterAdded:Connect(setupCharacter)

runService.Heartbeat:Connect(function()
	if not hum or not torso or not rs or not R_UPPER_LEN or hum.Health <= 0 then return end 

	local seat = hum.SeatPart
	if not seat or not seat:IsA("VehicleSeat") then
		if rs.C0 ~= RS_C0_CACHE then
			resetJoints()
		end
		return 
	end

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
