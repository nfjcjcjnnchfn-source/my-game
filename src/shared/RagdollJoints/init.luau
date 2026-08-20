local module = {}-- Joints made by roblox from the drooling zombie model
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local RigTypes = require(script.RigTypes)

local JOINTS_TAG = "__Ragdoll_Joints"
local RAGDOLLED_TAG = "__Ragdoll_Active"

local function CreateJoints(model, humanoid)
	CollectionService:AddTag(model, JOINTS_TAG)
	local attachments = RigTypes.getAttachments(model, humanoid.RigType)
	for name, objects in pairs(attachments) do
		local parent = model:FindFirstChild(name)
		if parent then
			local constraint = Instance.new("BallSocketConstraint")
			constraint.Name = "RagdollBallSocketConstraint"
			constraint.Attachment0 = objects.attachment0
			constraint.Attachment1 = objects.attachment1
			constraint.LimitsEnabled = true
			constraint.UpperAngle = objects.limits.UpperAngle
			constraint.TwistLimitsEnabled = true
			constraint.TwistLowerAngle = objects.limits.TwistLowerAngle
			constraint.TwistUpperAngle = objects.limits.TwistUpperAngle
			constraint.Parent = parent
		end
	end

	-- Instantiate NoCollisionConstraints:
	if humanoid.RigType == Enum.HumanoidRigType.R15 then
		local parts = RigTypes.getNoCollisions(model, humanoid.RigType)
		for _, objects in pairs(parts) do
			local constraint = Instance.new("NoCollisionConstraint")
			constraint.Name = "RagdollNoCollisionConstraint"
			constraint.Part0 = objects[1]
			constraint.Part1 = objects[2]
			constraint.Parent = objects[1]
		end
	end

end

function module:SetupJoints(model, humanoid)
	assert(humanoid:IsDescendantOf(model))
	if CollectionService:HasTag(model, JOINTS_TAG) then
		return
	end
	

	-- Turn into loose body:
	CreateJoints(model, humanoid)
	-- Instantiate BallSocketConstraints:

end

function module:Ragdoll(model, humanoid, fall)
	assert(humanoid:IsDescendantOf(model))
	if fall and CollectionService:HasTag(model, RAGDOLLED_TAG) then
		return
	end

	CollectionService:AddTag(model, RAGDOLLED_TAG)
	if CollectionService:HasTag(model, JOINTS_TAG) then
		return
	end
	-- Turn into loose body:

end

return module
