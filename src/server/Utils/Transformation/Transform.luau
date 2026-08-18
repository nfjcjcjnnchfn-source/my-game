local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Remotes = ReplicatedStorage:WaitForChild("Events")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local TransformFolder = Remotes:WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

local Utils = ServerScriptService:WaitForChild("Utils")

local TransformList = require(Public:WaitForChild("Transformations"))
local ToolOrder = require(Utils:WaitForChild("ToolOrder"))
local Transformations = ServerStorage:WaitForChild("Transformations")

local STASH_NAME = "TransformStash"
local RESTORE_TIMEOUT = 5
local RESTORE_SETTLE = 0.15
local RESTORE_PASSES = 4

local function GetStash(plr: Player): Folder
	local stash = plr:FindFirstChild(STASH_NAME)

	if stash and stash:IsA("Folder") then
		return stash
	end

	stash = Instance.new("Folder")
	stash.Name = STASH_NAME
	stash.Parent = plr

	return stash
end

local function StashTools(plr: Player, char: Model?): string?
	local stash = GetStash(plr)
	local equippedName = nil

	local order = tonumber(stash:GetAttribute("NextOrder")) or 0

	local function Keep(item: Instance)
		order += 1
		if item:GetAttribute("ToolOrderIndex") == nil then
			item:SetAttribute("ToolOrderIndex", order)
		end
		item.Parent = stash
	end

	local backpack = plr:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, item in backpack:GetChildren() do
			if item:IsA("Tool") then
				Keep(item)
			end
		end
	end

	if char then
		for _, item in char:GetChildren() do
			if item:IsA("Tool") then
				if not equippedName then
					equippedName = item.Name
				end
				Keep(item)
			end
		end
	end

	stash:SetAttribute("NextOrder", order)

	return equippedName
end

local function MoveBack(plr: Player, stash: Folder): boolean
	local backpack = plr:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end

	local list = {}

	for _, item in stash:GetChildren() do
		if item:IsA("Tool") then
			list[#list + 1] = {
				tool = item,
				name = item.Name,
				stored = tonumber(item:GetAttribute("ToolOrderIndex")) or 0,
			}
		end
	end

	if #list == 0 then
		return true
	end

	table.sort(list, function(a, b)
		return a.stored < b.stored
	end)

	local kept = {}

	for _, entry in list do
		kept[entry.name] = true
	end

	for _, item in backpack:GetChildren() do
		if item:IsA("Tool") and kept[item.Name] then
			item:Destroy()
		end
	end

	ToolOrder.Sort(list)

	for _, entry in list do
		entry.tool:SetAttribute("ToolOrderIndex", nil)
		entry.tool.Parent = backpack
	end

	stash:SetAttribute("NextOrder", nil)

	ToolOrder.Apply(plr)

	return true
end

local function RestoreTools(plr: Player, equippedName: string?)
	local stash = plr:FindFirstChild(STASH_NAME)
	if not stash or not stash:IsA("Folder") then
		return
	end

	local deadline = os.clock() + RESTORE_TIMEOUT

	while os.clock() < deadline do
		if not plr.Parent then
			return
		end

		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if hum and plr:FindFirstChildOfClass("Backpack") then
			break
		end

		task.wait(0.05)
	end

	if not plr.Parent then
		return
	end

	for _ = 1, RESTORE_PASSES do
		task.wait(RESTORE_SETTLE)

		if not plr.Parent then
			return
		end

		pcall(MoveBack, plr, stash)

		if #stash:GetChildren() == 0 then
			break
		end
	end

	pcall(ToolOrder.Apply, plr)

	if not equippedName then
		return
	end

	local backpack = plr:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end

	local tool = backpack:FindFirstChild(equippedName)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if tool and tool:IsA("Tool") and hum and hum.Health > 0 then
		pcall(function()
			hum:EquipTool(tool)
		end)
	end
end

return function(Plr: Player, TransformId: string)
	if Plr:GetAttribute("Transforming") then
		return false
	end

	local TransformData = TransformList[TransformId]
	local TransformModel = Transformations:FindFirstChild(TransformId)
	if not TransformData or not TransformModel then
		return false
	end

	local PlrChar = Plr.Character
	if not PlrChar then return false end

	local PlrHum = PlrChar:FindFirstChildOfClass("Humanoid")
	if not PlrHum or PlrHum.Health <= 0 then return false end

	local OldRootPart = PlrChar:FindFirstChild("HumanoidRootPart")
	if not OldRootPart then return false end

	Plr:SetAttribute("Transforming", true)

	Event:FireClient(Plr, 0)

	local EquippedToolName = StashTools(Plr, PlrChar)

	local NewChar = TransformModel:Clone()
	NewChar.Name = Plr.Name
	NewChar:SetAttribute("Transformation", true)

	local NewRootPart = NewChar:FindFirstChild("HumanoidRootPart")
	if not NewRootPart then
		NewChar:Destroy()
		Plr:SetAttribute("Transforming", nil)
		task.spawn(RestoreTools, Plr, EquippedToolName)
		return false
	end

	local OldHum = NewChar:FindFirstChildOfClass("Humanoid")
	if OldHum then
		OldHum:Destroy()
	end

	local NewHumanoid = PlrHum:Clone()
	NewHumanoid.Parent = NewChar

	NewChar.PrimaryPart = NewRootPart
	NewRootPart.CFrame = OldRootPart.CFrame

	for _, part in ipairs(NewChar:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			if not part:FindFirstAncestorWhichIsA("Accessory") then
				part.CanCollide = true
			end
		end
	end

	NewHumanoid.AutoRotate = true
	NewHumanoid.PlatformStand = false

	local PlrAnim = PlrChar:FindFirstChild("Animate")
	if PlrAnim then
		local NewAnim = PlrAnim:Clone()
		NewAnim.Parent = NewChar
	end

	NewChar.Parent = workspace

	local OldChar = PlrChar
	Plr.Character = NewChar

	task.defer(function()
		if OldChar and OldChar.Parent then
			StashTools(Plr, OldChar)
			OldChar:Destroy()
		end
	end)

	Event:FireClient(Plr, 1)

	task.spawn(RestoreTools, Plr, EquippedToolName)

	task.delay(0.5, function()
		Plr:SetAttribute("Transforming", nil)
	end)

	return true
end