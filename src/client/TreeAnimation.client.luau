local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")


local SWAY_ANGLE = 3
local SWAY_SPEED = 1.2
local SWAY_AXIS = Vector3.new(0, 0, 1)

local treesModel = Workspace:WaitForChild("Trees")


type LeafData = { part: BasePart, origin: CFrame, phase: number }
local leaves: { LeafData } = {}

for _, tree in ipairs(treesModel:GetChildren()) do
	if tree:IsA("Model") then
		for _, obj in ipairs(tree:GetDescendants()) do
			if obj:IsA("UnionOperation") then
				table.insert(leaves, {
					part = obj,
					origin = obj.CFrame,

					phase = math.random() * math.pi * 2,
				})
			end
		end
	end
end

local maxAngle = math.rad(SWAY_ANGLE)


RunService.Heartbeat:Connect(function()
	local t = time() * SWAY_SPEED
	for _, leaf in ipairs(leaves) do
		local angle = math.sin(t + leaf.phase) * maxAngle
		leaf.part.CFrame = leaf.origin * CFrame.fromAxisAngle(SWAY_AXIS, angle)
	end
end)