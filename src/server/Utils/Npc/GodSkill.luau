local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Services = ServerScriptService:WaitForChild("Services")
local Utils = ServerScriptService:WaitForChild("Utils")
local NpcUtils = Utils:WaitForChild("Npc")
local Items = ServerStorage:WaitForChild("Items")

local DataManager = require(Services:WaitForChild("DataManager"))
local NpcConfig = require(NpcUtils:WaitForChild("NpcConfig"))
local ToolOrder = require(Utils:WaitForChild("ToolOrder"))

local BRANCH = "Equipments"
local LIST_NAME = "GodSkills"
local ATTRIBUTE_PREFIX = "GodSkill_"
local REMOTE_NAME = "EffectGui"

local GodSkill = {}

local Generator = Random.new(os.clock() * 1e6)

local function GetRemote(): RemoteEvent
	local events = ReplicatedStorage:FindFirstChild("Events")
	if not events then
		events = Instance.new("Folder")
		events.Name = "Events"
		events.Parent = ReplicatedStorage
	end

	local remote = events:FindFirstChild(REMOTE_NAME)
	if not remote or not remote:IsA("RemoteEvent") then
		if remote then
			remote:Destroy()
		end
		remote = Instance.new("RemoteEvent")
		remote.Name = REMOTE_NAME
		remote.Parent = events
	end

	return remote
end

local Remote = GetRemote()

local function GetFolder(): Instance?
	local folderName = NpcConfig.GodSkill.FolderName
	local folder = Items:FindFirstChild(folderName)
	if folder then
		return folder
	end

	return Items:WaitForChild(folderName, 10)
end

local function GetList(data, create: boolean?)
	if type(data) ~= "table" then
		return nil
	end

	local branch = data[BRANCH]
	if type(branch) ~= "table" then
		if not create then
			return nil
		end
		branch = {}
		data[BRANCH] = branch
	end

	local list = branch[LIST_NAME]
	if type(list) ~= "table" then
		if not create then
			return nil
		end
		list = {}
		branch[LIST_NAME] = list
	end

	return list
end

function GodSkill.Owns(data, name: string): boolean
	local list = GetList(data, false)
	if not list then
		return false
	end

	return table.find(list, name) ~= nil
end

function GodSkill.Push(plr: Player, data)
	local list = GetList(data, false)
	local owned = {}

	if list then
		for _, name in list do
			if type(name) == "string" and name ~= "" then
				owned[name] = true
			end
		end
	end

	for _, entry in NpcConfig.GodSkills do
		plr:SetAttribute(ATTRIBUTE_PREFIX .. entry.ToolName, owned[entry.ToolName] == true)
	end

	return owned
end

function GodSkill.HasTool(plr: Player, name: string): boolean
	local backpack = plr:FindFirstChildOfClass("Backpack")
	if backpack and backpack:FindFirstChild(name) then
		return true
	end

	local char = plr.Character
	if char and char:FindFirstChild(name) then
		return true
	end

	return false
end

function GodSkill.GiveTool(plr: Player, name: string): boolean
	if GodSkill.HasTool(plr, name) then
		return true
	end

	local folder = GetFolder()
	if not folder then
		return false
	end

	local template = folder:FindFirstChild(name)
	if not template or not template:IsA("Tool") then
		return false
	end

	local backpack = plr:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end

	local tool = template:Clone()
	tool.Enabled = true

	ToolOrder.Insert(plr, tool)

	return true
end

function GodSkill.LoadOnSpawn(plr: Player, data)
	local loaded = false

	for _, entry in NpcConfig.GodSkills do
		if GodSkill.Owns(data, entry.ToolName) then
			if GodSkill.GiveTool(plr, entry.ToolName) then
				loaded = true
			end
		end
	end

	ToolOrder.Schedule(plr)

	return loaded
end

function GodSkill.Notify(plr: Player, gui: string, sound: string)
	if not plr or not plr.Parent then
		return
	end

	Remote:FireClient(plr, gui, sound, NpcConfig.GodSkill.Duration)
end

function GodSkill.TryDrop(plr: Player, skillName: string?): boolean
	if not plr or not plr.Parent then
		return false
	end
	if plr:GetAttribute("DataLoaded") ~= true then
		return false
	end

	local shared = NpcConfig.GodSkill
	local entry = NpcConfig.GetGodSkill(skillName)
	if not entry then
		return false
	end

	local data = DataManager:GetPlayerData(plr)
	if not data then
		return false
	end

	if GodSkill.Owns(data, entry.ToolName) then
		return false
	end

	if Generator:NextNumber() > entry.Chance then
		GodSkill.Notify(plr, shared.FailedGui, shared.FailedSound)
		return false
	end

	local saved = false

	DataManager:UpdatePlayerData(plr, function(dt)
		local list = GetList(dt, true)
		if not list then
			return
		end
		if table.find(list, entry.ToolName) then
			return
		end
		table.insert(list, entry.ToolName)
		saved = true
	end)

	if not saved then
		return false
	end

	GodSkill.Push(plr, DataManager:GetPlayerData(plr))
	GodSkill.GiveTool(plr, entry.ToolName)
	GodSkill.Notify(plr, shared.AcquiredGui, shared.AcquiredSound)

	return true
end

return GodSkill