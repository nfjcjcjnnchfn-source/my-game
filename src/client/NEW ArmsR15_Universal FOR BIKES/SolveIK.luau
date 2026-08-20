local function solveIK(originCF, targetPos, l1, l2, poleOffset)
	poleOffset = poleOffset or 0
	local localized = originCF:pointToObjectSpace(targetPos)
	local l3 = localized.magnitude

	local lookCF = CFrame.lookAt(originCF.p, targetPos, originCF.UpVector)
	local planeCF = lookCF * CFrame.Angles(0, 0, poleOffset)

	if l3 < math.max(l2, l1) - math.min(l2, l1) then
		return planeCF * CFrame.new(0, 0, math.max(l2, l1) - math.min(l2, l1) - l3), -math.pi/2, math.pi
	elseif l3 > l1 + l2 then
		return planeCF * CFrame.new(0, 0, l1 + l2 - l3), math.pi/2, 0
	else
		local a1 = -math.acos(math.clamp((-(l2 * l2) + (l1 * l1) + (l3 * l3)) / (2 * l1 * l3), -1, 1))
		local a2 = math.acos(math.clamp(((l2 * l2) - (l1 * l1) + (l3 * l3)) / (2 * l2 * l3), -1, 1))
		return planeCF, a1 + math.pi/2, a2 - a1
	end
end

return solveIK