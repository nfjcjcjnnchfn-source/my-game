local ServerStorage = game:GetService("ServerStorage")

local Items = {};

local ItemsStorage = ServerStorage:WaitForChild("Items")
local WeightStorage = ItemsStorage:WaitForChild("Weights")

local function SettupItem(Item : Tool)
	Item.CanBeDropped = false
	for _, itm in Item:GetDescendants() do
		if itm:IsA("Part") or itm:IsA("MeshPart") or itm:IsA("UnionOperation") then
			itm.CanCollide = false
			itm.CanQuery = false
			itm.CanTouch = false
			itm.Massless = true
			itm.Anchored = false
			itm.EnableFluidForces = false
			itm.CastShadow = false
		end
	end
	if not Item:FindFirstChildOfClass("LocalScript") then
		local Animator = script:WaitForChild("Animator"):Clone()
		Animator.Parent = Item
		Animator.Enabled = true
	end
end

function Items:Init()
	for _, Weight in WeightStorage:GetChildren() do
		if not Weight:IsA("Tool") then continue end
		SettupItem(Weight)
	end
end

return Items;