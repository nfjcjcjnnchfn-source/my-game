local shared = game:GetService("ReplicatedStorage")
local config = require(shared:WaitForChild("GameConfig"))
local decimal = require(shared:WaitForChild("AscensionDecimal"))
local balance = require(shared:WaitForChild("AscensionBalance"))
local rules = {}
local params = setmetatable({}, {__mode="k"})
local currencies = {}
for i,name in ipairs(config.Currencies) do currencies[name] = i end

function rules.valid(n)
	return type(n) == "number" and n >= 0 and n < 1e301
end

function rules.read(part)
	if not part or part.Name ~= "Button" or not part:IsA("BasePart") then return end
	local node = part.Parent
	while node and node ~= workspace and not currencies[node.Name] do node = node.Parent end
	if not node or node == workspace then return end
	local award = node.Name
	local lane = currencies[award]
	local index = part:GetAttribute("EconomyTier")
	local world = part:GetAttribute("ButtonWorld")
	if not index or (world ~= 1 and world ~= 2) then return end
	local source = config.Currencies[math.max(1,lane-1)]
	local earn = part:FindFirstChild("Earn")
	local price = part:FindFirstChild(lane == 2 and "ForValue" or "Requires")
	local currency = part:FindFirstChild("For")
	if not earn or not earn:IsA("ValueBase") then return end
	if lane > 1 and (not currency or not currency:IsA("StringValue") or currency.Value ~= source) then return end
	local amount = decimal.parse(earn.Value)
	local need
	if price and price:IsA("ValueBase") then
		need = decimal.parse(price.Value)
	elseif not price and lane == 1 and index == 1 then
		need = "0"
	end
	if not amount or amount == "0" or not need or (need == "0" and (lane ~= 1 or index ~= 1)) then return end
	if index and (type(index) ~= "number" or index < 1 or index%1 ~= 0) then return end
	need = balance.requirement(lane,need)
	if not need then return end
	local value = decimal.number(need)
	return {world=world,index=index, lane=lane, award=award, source=source, amount=amount, earn=decimal.number(amount),
		need=need, cost=lane == 2 and value or 0, threshold=lane ~= 2 and value or 0, reset=config.ResetsOnAward[award]}
end

function rules.canUse(data,pad)
	if not data or not pad then return false end
	local player = data.Parent
	if not player or not player:GetAttribute("EconomyReady") or not balance.allowed(player,pad) then return false end
	local source = data:FindFirstChild(pad.source)
	local exact = source and source:GetAttribute("Exact")
	return exact ~= nil and balance.afford(pad,exact)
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