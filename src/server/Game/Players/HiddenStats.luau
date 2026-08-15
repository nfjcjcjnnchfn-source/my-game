local ServerScriptService = game:GetService("ServerScriptService")

local Services = ServerScriptService:WaitForChild("Services")
local DataManager = require(Services:WaitForChild("DataManager"))



local FOLDER_NAME = "HiddenStats"

local STATS = {
	Bloodline = { Parent = "Stats", Key = "Bloodline", Default = 0 },
}

local HiddenStats = {}

HiddenStats.FolderName = FOLDER_NAME
HiddenStats.Stats = STATS

local function ReadProfileValue(data, def: { Parent: string, Key: string, Default: number }): number
	if type(data) ~= "table" then return def.Default end

	local branch = data[def.Parent]
	if type(branch) ~= "table" then return def.Default end

	local value = tonumber(branch[def.Key])
	if not value then return def.Default end

	return value
end

function HiddenStats.GetFolder(plr: Player, create: boolean?): Folder?
	if not plr or not plr.Parent then return nil end

	local folder = plr:FindFirstChild(FOLDER_NAME)
	if folder and folder:IsA("Folder") then
		return folder
	end

	if not create then return nil end

	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = plr

	return folder
end

function HiddenStats.GetValueObject(plr: Player, name: string, create: boolean?): NumberValue?
	local def = STATS[name]
	if not def then return nil end

	local folder = HiddenStats.GetFolder(plr, create)
	if not folder then return nil end

	local object = folder:FindFirstChild(name)
	if object and object:IsA("NumberValue") then
		return object
	end

	if not create then return nil end

	object = Instance.new("NumberValue")
	object.Name = name
	object.Value = def.Default
	object.Parent = folder

	return object
end


function HiddenStats.Create(plr: Player, data)
	local folder = HiddenStats.GetFolder(plr, true)
	if not folder then return nil end

	for name, def in STATS do
		local object = folder:FindFirstChild(name)

		if not object or not object:IsA("NumberValue") then
			if object then object:Destroy() end

			object = Instance.new("NumberValue")
			object.Name = name
			object.Parent = folder
		end

		object.Value = ReadProfileValue(data, def)
	end

	return folder
end

function HiddenStats.Get(plr: Player, name: string): number
	local def = STATS[name]
	if not def then return 0 end

	local object = HiddenStats.GetValueObject(plr, name, false)
	if object then
		return object.Value
	end

	return ReadProfileValue(DataManager:GetPlayerData(plr), def)
end

function HiddenStats.Set(plr: Player, name: string, value: number): number?
	local def = STATS[name]
	if not def then return nil end

	local target = math.max(0, math.floor(tonumber(value) or 0))

	local ok = DataManager:UpdatePlayerData(plr, function(dt)
		local branch = dt[def.Parent]
		if type(branch) ~= "table" then
			branch = {}
			dt[def.Parent] = branch
		end
		branch[def.Key] = target
	end)

	if not ok then return nil end

	local object = HiddenStats.GetValueObject(plr, name, true)
	if object then
		object.Value = target
	end

	return target
end


function HiddenStats.Add(plr: Player, name: string, amount: number): number?
	local def = STATS[name]
	if not def then return nil end

	local delta = tonumber(amount) or 0
	if delta == 0 then return HiddenStats.Get(plr, name) end

	local newValue = nil

	local ok = DataManager:UpdatePlayerData(plr, function(dt)
		local branch = dt[def.Parent]
		if type(branch) ~= "table" then
			branch = {}
			dt[def.Parent] = branch
		end

		local current = tonumber(branch[def.Key]) or def.Default
		newValue = math.max(0, math.floor(current + delta))
		branch[def.Key] = newValue
	end)

	if not ok or not newValue then return nil end

	local object = HiddenStats.GetValueObject(plr, name, true)
	if object then
		object.Value = newValue
	end

	return newValue
end

return HiddenStats