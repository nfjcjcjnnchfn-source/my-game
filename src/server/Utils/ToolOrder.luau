local Players = game:GetService("Players")

local ToolOrder = {}

local HOLDER_NAME = "ToolOrderHolder"

local RANKS = {
	Fists = 2,
	Punch = 3,
	Stomp = 4,
	Hercules = 5,
	Ares = 6,
	Poseidon = 7,
}

local WEIGHT_RANK = 1

local Pending = setmetatable({}, { __mode = "k" })
local Busy = setmetatable({}, { __mode = "k" })
local Watched = setmetatable({}, { __mode = "k" })

local Started = false

local function GetHolder(plr: Player): Folder
	local holder = plr:FindFirstChild(HOLDER_NAME)

	if holder and holder:IsA("Folder") then
		return holder
	end

	holder = Instance.new("Folder")
	holder.Name = HOLDER_NAME
	holder.Parent = plr

	return holder
end

function ToolOrder.GetRank(name: string): number
	local rank = RANKS[name]
	if rank then
		return rank
	end
	return WEIGHT_RANK
end

function ToolOrder.Sort(list)
	for index, entry in list do
		entry.order = index
		entry.rank = ToolOrder.GetRank(entry.name or (entry.tool and entry.tool.Name) or "")
	end

	table.sort(list, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.order < b.order
	end)

	return list
end

function ToolOrder.Apply(plr: Player): boolean
	if not plr or not plr.Parent then
		return false
	end

	local backpack = plr:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end

	if Busy[plr] then
		return false
	end

	local list = {}

	for _, item in backpack:GetChildren() do
		if item:IsA("Tool") then
			list[#list + 1] = { tool = item, name = item.Name }
		end
	end

	if #list < 2 then
		return true
	end

	ToolOrder.Sort(list)

	local sorted = true

	for index = 2, #list do
		if list[index].order < list[index - 1].order then
			sorted = false
			break
		end
	end

	if sorted then
		return true
	end

	Busy[plr] = true

	local holder = GetHolder(plr)

	for _, entry in list do
		if entry.tool.Parent == backpack then
			entry.tool.Parent = holder
		end
	end

	for _, entry in list do
		if entry.tool.Parent == holder then
			entry.tool.Parent = backpack
		end
	end

	Busy[plr] = nil

	return true
end

function ToolOrder.Schedule(plr: Player)
	if not plr or not plr.Parent then
		return
	end

	if Pending[plr] or Busy[plr] then
		return
	end

	Pending[plr] = true

	task.defer(function()
		Pending[plr] = nil

		if plr.Parent then
			pcall(ToolOrder.Apply, plr)
		end
	end)
end

function ToolOrder.Insert(plr: Player, tool: Tool): boolean
	if not plr or not plr.Parent or not tool then
		return false
	end

	local backpack = plr:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end

	tool.Parent = backpack
	ToolOrder.Schedule(plr)

	return true
end

local function WatchBackpack(plr: Player, backpack: Instance)
	if not backpack:IsA("Backpack") then
		return
	end

	backpack.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			ToolOrder.Schedule(plr)
		end
	end)

	ToolOrder.Schedule(plr)
end

local function Watch(plr: Player)
	if Watched[plr] then
		return
	end
	Watched[plr] = true

	plr.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			WatchBackpack(plr, child)
		end
	end)

	local existing = plr:FindFirstChildOfClass("Backpack")
	if existing then
		WatchBackpack(plr, existing)
	end
end

function ToolOrder.Init()
	if Started then
		return
	end
	Started = true

	Players.PlayerAdded:Connect(Watch)

	for _, plr in Players:GetPlayers() do
		Watch(plr)
	end
end

ToolOrder.Init()

return ToolOrder