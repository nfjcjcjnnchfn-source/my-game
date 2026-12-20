local defaults = require(script.Parent:WaitForChild("PortalConfig")).Defaults

return function(part, portal, position)
	local gui = part:FindFirstChild(portal.mainName or defaults.mainName, true)
	local anchor = gui and gui:IsA("BillboardGui") and (gui.Adornee or gui.Parent) or part
	if anchor:IsA("Attachment") then return (position - anchor.WorldPosition).Magnitude, anchor end
	if not anchor:IsA("BasePart") then
		anchor = part:IsA("BasePart") and part or part:FindFirstChildWhichIsA("BasePart", true)
	end
	if not anchor then return math.huge end
	local point = anchor.CFrame:PointToObjectSpace(position)
	local half = anchor.Size * 0.5
	local nearest = Vector3.new(math.clamp(point.X,-half.X,half.X), math.clamp(point.Y,-half.Y,half.Y), math.clamp(point.Z,-half.Z,half.Z))
	return (point - nearest).Magnitude, anchor
end
