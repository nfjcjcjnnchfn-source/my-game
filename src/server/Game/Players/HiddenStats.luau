local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = ServerScriptService:WaitForChild("Services")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local DataManager = require(Services:WaitForChild("DataManager"))
local BloodlineData = require(Public:WaitForChild("BloodlineData"))

local FOLDER_NAME = "HiddenStats"
local BRANCH = "Stats"

local FIRST_TIER = BloodlineData.Tiers[1]

local NUMBER_STATS = {
	Bloodline = FIRST_TIER.Start,
	BloodlineTier = 1,
	BloodlineMultiplier = FIRST_TIER.Multiplier,
}

local STRING_STATS = {
	BloodlineRank = FIRST_TIER.Rank,
	BloodlineRace = "",
}

local HiddenStats = {}

HiddenStats.FolderName = FOLDER_NAME

local function GetBranch(data)
	if type(data) ~= "table" then
		return nil
	end

	local branch = data[BRANCH]
	if type(branch) ~= "table" then
		branch = {}
		data[BRANCH] = branch
	end

	return branch
end

local function Normalize(data)
	local branch = GetBranch(data)
	if not branch then
		return nil
	end

	local isLegacy = branch.BloodlineTier == nil or branch.Bloodline == nil

	local tierIndex = BloodlineData.GetTierIndex(branch.BloodlineTier)
	local tier = BloodlineData.Tiers[tierIndex]

	local value
	if isLegacy then
		value = tier.Start
	else
		value = math.floor(tonumber(branch.Bloodline) or tier.Start)
		if value < 0 then
			value = 0
		end
		if value > tier.Start then
			value = tier.Start
		end
	end

	local race = BloodlineData.GetRace(branch.BloodlineRace) or ""
	if tierIndex < BloodlineData.RaceTier then
		race = ""
	end

	branch.Bloodline = value
	branch.BloodlineTier = tierIndex
	branch.BloodlineMultiplier = tier.Multiplier
	branch.BloodlineRank = tier.Rank
	branch.BloodlineRace = race

	return {
		Bloodline = value,
		Tier = tierIndex,
		Multiplier = tier.Multiplier,
		Rank = tier.Rank,
		Race = race,
		Spent = 0,
		Advanced = false,
	}
end

local function EnsureValue(folder: Folder, name: string, className: string, default: any)
	local object = folder:FindFirstChild(name)

	if object and object.ClassName == className then
		return object
	end

	if object then
		object:Destroy()
	end

	object = Instance.new(className)
	object.Name = name
	object.Value = default
	object.Parent = folder

	return object
end

function HiddenStats.GetFolder(plr: Player, create: boolean?): Folder?
	if not plr or not plr.Parent then
		return nil
	end

	local folder = plr:FindFirstChild(FOLDER_NAME)
	if folder and folder:IsA("Folder") then
		return folder
	end

	if not create then
		return nil
	end

	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = plr

	return folder
end

function HiddenStats.GetValueObject(plr: Player, name: string, create: boolean?)
	local numberDefault = NUMBER_STATS[name]
	local stringDefault = STRING_STATS[name]

	if numberDefault == nil and stringDefault == nil then
		return nil
	end

	local folder = HiddenStats.GetFolder(plr, create)
	if not folder then
		return nil
	end

	local className = numberDefault ~= nil and "NumberValue" or "StringValue"
	local object = folder:FindFirstChild(name)

	if object and object.ClassName == className then
		return object
	end

	if not create then
		return nil
	end

	return EnsureValue(folder, name, className, numberDefault ~= nil and numberDefault or stringDefault)
end

function HiddenStats.Push(plr: Player, state)
	if not state then
		return false
	end

	local folder = HiddenStats.GetFolder(plr, true)
	if not folder then
		return false
	end

	EnsureValue(folder, "Bloodline", "NumberValue", state.Bloodline).Value = state.Bloodline
	EnsureValue(folder, "BloodlineTier", "NumberValue", state.Tier).Value = state.Tier
	EnsureValue(folder, "BloodlineMultiplier", "NumberValue", state.Multiplier).Value = state.Multiplier
	EnsureValue(folder, "BloodlineRank", "StringValue", state.Rank).Value = state.Rank
	EnsureValue(folder, "BloodlineRace", "StringValue", state.Race or "").Value = state.Race or ""

	plr:SetAttribute("BloodlineMultiplier", state.Multiplier)
	plr:SetAttribute("BloodlineRank", state.Rank)
	plr:SetAttribute("BloodlineRace", state.Race or "")

	return true
end

function HiddenStats.Create(plr: Player, data)
	local state = Normalize(data)
	if not state then
		return nil
	end

	local folder = HiddenStats.GetFolder(plr, true)
	if not folder then
		return nil
	end

	HiddenStats.Push(plr, state)

	return folder
end

function HiddenStats.GetState(plr: Player)
	local data = DataManager:GetPlayerData(plr)
	if not data then
		return nil
	end

	return Normalize(data)
end

function HiddenStats.Get(plr: Player, name: string)
	local object = HiddenStats.GetValueObject(plr, name, false)
	if object then
		return object.Value
	end

	local state = HiddenStats.GetState(plr)
	if not state then
		if NUMBER_STATS[name] ~= nil then
			return NUMBER_STATS[name]
		end
		return STRING_STATS[name]
	end

	if name == "Bloodline" then
		return state.Bloodline
	elseif name == "BloodlineTier" then
		return state.Tier
	elseif name == "BloodlineMultiplier" then
		return state.Multiplier
	elseif name == "BloodlineRank" then
		return state.Rank
	elseif name == "BloodlineRace" then
		return state.Race
	end

	return nil
end

function HiddenStats.Set(plr: Player, name: string, value: any)
	if name ~= "Bloodline" then
		return nil
	end

	local result = nil

	local ok = DataManager:UpdatePlayerData(plr, function(dt)
		local state = Normalize(dt)
		if not state then
			return
		end

		local tier = BloodlineData.Tiers[state.Tier]
		local target = math.clamp(math.floor(tonumber(value) or 0), 0, tier.Start)

		dt[BRANCH].Bloodline = target

		result = {
			Bloodline = target,
			Tier = state.Tier,
			Multiplier = tier.Multiplier,
			Rank = tier.Rank,
			Race = state.Race,
			Spent = 0,
			Advanced = false,
		}
	end)

	if not ok or not result then
		return nil
	end

	HiddenStats.Push(plr, result)

	return result
end

function HiddenStats.Consume(plr: Player, amount: number)
	local cost = math.floor(tonumber(amount) or 0)
	if cost <= 0 then
		return nil
	end

	local result = nil

	local ok = DataManager:UpdatePlayerData(plr, function(dt)
		local state = Normalize(dt)
		if not state then
			return
		end

		local tierIndex = state.Tier
		local value = state.Bloodline - cost
		local spent = math.min(cost, state.Bloodline)
		local advanced = false

		if value <= 0 then
			local nextIndex = BloodlineData.GetNextTierIndex(tierIndex)
			if nextIndex ~= tierIndex then
				tierIndex = nextIndex
				value = BloodlineData.Tiers[tierIndex].Start
				advanced = true
			else
				value = 0
			end
		end

		local tier = BloodlineData.Tiers[tierIndex]
		local branch = dt[BRANCH]

		local race = state.Race
		if tierIndex < BloodlineData.RaceTier then
			race = ""
		end

		branch.Bloodline = value
		branch.BloodlineTier = tierIndex
		branch.BloodlineMultiplier = tier.Multiplier
		branch.BloodlineRank = tier.Rank
		branch.BloodlineRace = race

		result = {
			Bloodline = value,
			Tier = tierIndex,
			Multiplier = tier.Multiplier,
			Rank = tier.Rank,
			Race = race,
			Spent = spent,
			Advanced = advanced,
		}
	end)

	if not ok or not result then
		return nil
	end

	HiddenStats.Push(plr, result)

	return result
end

function HiddenStats.SetRace(plr: Player, race: any)
	local target = BloodlineData.GetRace(race)
	if not target then
		return nil
	end

	local result = nil

	local ok = DataManager:UpdatePlayerData(plr, function(dt)
		local state = Normalize(dt)
		if not state then
			return
		end

		if state.Tier < BloodlineData.RaceTier then
			return
		end

		if state.Race ~= "" then
			return
		end

		local tier = BloodlineData.Tiers[state.Tier]

		dt[BRANCH].BloodlineRace = target

		result = {
			Bloodline = state.Bloodline,
			Tier = state.Tier,
			Multiplier = tier.Multiplier,
			Rank = tier.Rank,
			Race = target,
			Spent = 0,
			Advanced = false,
		}
	end)

	if not ok or not result then
		return nil
	end

	HiddenStats.Push(plr, result)

	return result
end

function HiddenStats.Add(plr: Player, name: string, amount: number)
	if name ~= "Bloodline" then
		return nil
	end

	local delta = math.floor(tonumber(amount) or 0)
	if delta >= 0 then
		return HiddenStats.Get(plr, "Bloodline")
	end

	local state = HiddenStats.Consume(plr, -delta)
	if not state then
		return nil
	end

	return state.Bloodline
end

return HiddenStats