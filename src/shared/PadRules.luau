local shared = game:GetService("ReplicatedStorage")
local config = require(shared:WaitForChild("GameConfig"))
local rules = {}
local currencies = {}
local params = setmetatable({}, {__mode = "k"})

for index, name in ipairs(config.Currencies) do
	currencies[name] = index
end

function rules.valid(value)
	return type(value) == "number" and value >= 0 and value < math.huge
end

local function amount(value)
	if value == nil or value == "" then return 0 end
	if type(value) == "number" then return value end
	if type(value) ~= "string" then return nil end
	local raw = string.lower((value:gsub("[%s,]", "")))
	local number, suffix = raw:match("^(%d+%.?%d*)(%a*)$")
	local scale = suffix == "" and 1 or config.SuffixMap[suffix]
	if number and scale then return tonumber(number) * scale end
end

function rules.read(part)
	if not part or part.Name ~= "Button" or not part:IsA("BasePart") then return end
	local node = part
	local values = {}
	while node and node ~= workspace do
		for _, key in ipairs({"Earn", "For", "ForValue", "Requires"}) do
			if values[key] == nil then
				local child = node:FindFirstChild(key)
				if child and child:IsA("ValueBase") then values[key] = child.Value end
			end
		end
		if currencies[node.Name] then break end
		node = node.Parent
	end
	if not node or node == workspace then return end
	local award = node.Name
	local earn = amount(values.Earn)
	local cost = amount(values.ForValue)
	local threshold = amount(values.Requires)
	local source = values.For
	if source == "" then source = nil end
	if not rules.valid(earn) or earn == 0 or not rules.valid(cost) or not rules.valid(threshold) then return end
	if source and not currencies[source] then return end
	local reset = config.ResetsOnAward[award]
	if reset then
		if not source or not table.find(reset, source) then return end
		if threshold == 0 then threshold = cost end
		if threshold == 0 then return end
		cost = 0
	elseif cost > 0 then
		threshold = 0
		if not source or award == source then return end
	elseif award ~= "Cash" then
		return
	end
	return {award = award, earn = earn, cost = cost, source = source or "Cash", threshold = threshold, reset = reset}
end

function rules.canUse(data, pad)
	if not data or not pad then return false end
	local source = data:FindFirstChild(pad.source)
	if not source or not rules.valid(source.Value) or source.Value < pad.cost then return false end
	local required = pad.reset and source or data:FindFirstChild("Cash")
	return required ~= nil and required.Value >= pad.threshold
end

function rules.support(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local body = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not body or body.Health <= 0 or body.Sit or body.PlatformStand or root.Anchored then return end
	local state = body:GetState()
	if state ~= Enum.HumanoidStateType.Running and state ~= Enum.HumanoidStateType.Landed
		and state ~= Enum.HumanoidStateType.RunningNoPhysics then return end
	if body.FloorMaterial == Enum.Material.Air then return end
	local height = body.HipHeight + root.Size.Y * 0.5
	if body.RigType == Enum.HumanoidRigType.R6 then
		local leg = character:FindFirstChild("Left Leg")
		height = height + (leg and leg.Size.Y or 2)
	end
	local options = params[character]
	if not options then
		options = RaycastParams.new()
		options.FilterType = Enum.RaycastFilterType.Exclude
		options.FilterDescendantsInstances = {character}
		options.RespectCanCollide = true
		params[character] = options
	end
	options.CollisionGroup = root.CollisionGroup
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -height - 0.32, 0), options)
	if not hit or hit.Normal.Y < 0.75 or hit.Distance < height - 0.55 then return end
	local part = hit.Instance
	if part.Name ~= "Button" then return end
	if part:IsA("UnionOperation") then
		local p = part.CFrame:PointToObjectSpace(hit.Position)
		local size = part.Size
		local x, y, z = 2*p.X/size.X, 2*p.Y/size.Y, 2*p.Z/size.Z
		local radius
		if size.X < math.min(size.Y,size.Z)*0.3 then radius = y*y + z*z
		elseif size.Y < math.min(size.X,size.Z)*0.3 then radius = x*x + z*z
		elseif size.Z < math.min(size.X,size.Y)*0.3 then radius = x*x + y*y end
		if radius and radius > 1 then return end
	end
	return part
end

return rules
