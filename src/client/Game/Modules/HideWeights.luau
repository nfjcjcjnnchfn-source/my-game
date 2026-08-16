local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HideWeights = {}
HideWeights.ItemsCache = {}
HideWeights.SelfHided = false
HideWeights.OtherHided = false
HideWeights.Connections = {}

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local LocalData = require(Client:WaitForChild("LocalData"))
local Events = ReplicatedStorage:WaitForChild("Events")
local Settings = Events:WaitForChild("Settings")

if not LocalData.IsLoaded then 
	repeat task.wait(.1) until LocalData.IsLoaded 
end

local EXCLUDED_TOOLS = {"Fists", "Stomp"}

local function IsExcluded(tool)
	for _, name in pairs(EXCLUDED_TOOLS) do 
		if tool.Name == name then 
			return true 
		end 
	end 
	return false 
end

local function GetUniqueID(cacheTable, baseName)
	local id = baseName
	local counter = 0
	while cacheTable[id] ~= nil do
		counter = counter + 1
		id = baseName.."_"..tostring(counter)
	end
	return id
end

local function SaveObjectState(object)
	local state = {}

	if object:IsA("BasePart") or object:IsA("MeshPart") then
		state.OriginalTransparency = object.Transparency
		state.IsHidden = false
	end

	if object:IsA("Texture") or object:IsA("Decal") then
		state.OriginalTransparency = object.Transparency
		state.IsHidden = false
	end

	if object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") then
		state.OriginalEnabled = object.Enabled
		state.IsHidden = false
	end

	return state
end

local function ApplyObjectState(object, state)
	if not state then return end

	if (object:IsA("BasePart") or object:IsA("MeshPart")) and state.OriginalTransparency ~= nil then
		if state.IsHidden then
			object.Transparency = 1
		else
			object.Transparency = state.OriginalTransparency
		end
	end

	if (object:IsA("Texture") or object:IsA("Decal")) and state.OriginalTransparency ~= nil then
		if state.IsHidden then
			object.Transparency = 1
		else
			object.Transparency = state.OriginalTransparency
		end
	end

	if (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")) and state.OriginalEnabled ~= nil then
		if state.IsHidden then
			object.Enabled = false
		else
			object.Enabled = state.OriginalEnabled
		end
	end
end

local function CacheElementsRecursive(object, cacheTable)
	local elementsData = {}
	local descendants = object:GetDescendants()

	for _, child in descendants do
		if child:IsA("BasePart") or child:IsA("MeshPart") or 
			child:IsA("Texture") or child:IsA("Decal") or
			child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("Beam") then

			local id = GetUniqueID(cacheTable, child.Name)
			child:SetAttribute("HIDE_ID", id)

			local data = {
				Type = child.ClassName,
				State = SaveObjectState(child)
			}

			elementsData[id] = data
			cacheTable[id] = data
		end
	end

	return elementsData
end

local function HideElementsRecursive(object, cacheData)
	if cacheData then
		for id, data in pairs(cacheData) do
			if data.State then
				data.State.IsHidden = true
			end
		end
	end

	local descendants = object:GetDescendants()
	for _, child in descendants do
		if child:IsA("BasePart") or child:IsA("MeshPart") or 
			child:IsA("Texture") or child:IsA("Decal") then
			child.Transparency = 1
		end

		if child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("Beam") then
			child.Enabled = false
		end
	end
end

local function ShowElementsRecursive(object, cacheData)
	for id, data in pairs(cacheData) do
		if data.State then
			data.State.IsHidden = false
		end
	end

	for id, data in pairs(cacheData) do
		local descendants = object:GetDescendants()
		for _, child in descendants do
			if child:GetAttribute("HIDE_ID") == id then
				ApplyObjectState(child, data.State)
				break
			end
		end
	end
end

local function ShowAllElements(tool, playerId)
	local playerCache = HideWeights.ItemsCache[playerId]
	local weightId = tool:GetAttribute("HIDE_WEIGHT_ID")

	if weightId and playerCache and playerCache[weightId] then
		ShowElementsRecursive(tool, playerCache[weightId].Elements)
		tool:SetAttribute("HIDE_WEIGHT_ID", weightId)
	else
		local descendants = tool:GetDescendants()
		for _, child in descendants do
			if child:IsA("BasePart") or child:IsA("MeshPart") or 
				child:IsA("Texture") or child:IsA("Decal") then
				child.Transparency = 0
			end

			if child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("Beam") then
				child.Enabled = true
			end
		end
		tool:SetAttribute("HIDE_WEIGHT_ID", nil)
	end
end

local function GetAllTools(plr)
	local tools = {}
	local char = plr.Character

	if char then 
		for _, child in char:GetChildren() do 
			if child:IsA("Tool") and not IsExcluded(child) then 
				table.insert(tools, child) 
			end 
		end 
	end

	local backpack = plr:FindFirstChild("Backpack")
	if backpack then 
		for _, child in backpack:GetChildren() do 
			if child:IsA("Tool") and not IsExcluded(child) then 
				table.insert(tools, child) 
			end 
		end 
	end

	return tools
end

local function HideWeight(weight, playerId)
	if not weight or not weight:IsA("Tool") then return end
	if IsExcluded(weight) then return end

	if not HideWeights.ItemsCache[playerId] then 
		HideWeights.ItemsCache[playerId] = {} 
	end

	local playerCache = HideWeights.ItemsCache[playerId]
	local oldId = weight:GetAttribute("HIDE_WEIGHT_ID")

	if oldId and playerCache[oldId] then
		HideElementsRecursive(weight, playerCache[oldId].Elements)
		return
	end

	local cacheTable = {}
	local elementsData = CacheElementsRecursive(weight, cacheTable)

	if next(elementsData) ~= nil then
		local newId = GetUniqueID(playerCache, weight.Name)
		weight:SetAttribute("HIDE_WEIGHT_ID", newId)
		playerCache[newId] = {Name = weight.Name, Elements = elementsData}
		HideElementsRecursive(weight, elementsData)
	end
end

local function ShowWeight(weight, playerId)
	if not weight or not weight:IsA("Tool") then return end
	if IsExcluded(weight) then return end

	local playerCache = HideWeights.ItemsCache[playerId]
	if not playerCache then return end

	local weightId = weight:GetAttribute("HIDE_WEIGHT_ID")
	if weightId and playerCache[weightId] then
		ShowElementsRecursive(weight, playerCache[weightId].Elements)
	end
end

local function ShowAllPlayerWeights(plr)
	local playerId = plr.UserId
	local tools = GetAllTools(plr)

	for _, tool in pairs(tools) do 
		ShowAllElements(tool, playerId) 
	end
end

local function HideAllPlayerWeights(plr)
	local playerId = plr.UserId
	local tools = GetAllTools(plr)

	for _, tool in pairs(tools) do 
		HideWeight(tool, playerId) 
	end
end

local function SetupListeners(plr, isSelf)
	local playerId = plr.UserId

	local function onToolAdded(tool)
		if not tool:IsA("Tool") or IsExcluded(tool) then return end

		if isSelf then
			if HideWeights.SelfHided then 
				HideWeight(tool, playerId) 
			else 
				ShowAllElements(tool, playerId) 
			end
		else
			if HideWeights.OtherHided then 
				HideWeight(tool, playerId) 
			end
		end
	end

	local function onCharacterAdded(character)
		task.wait(0.1)

		if isSelf then
			if HideWeights.SelfHided then 
				for _, child in character:GetChildren() do 
					if child:IsA("Tool") and not IsExcluded(child) then 
						HideWeight(child, playerId) 
					end 
				end 
			end
		else
			if HideWeights.OtherHided then 
				for _, child in character:GetChildren() do 
					if child:IsA("Tool") and not IsExcluded(child) then 
						HideWeight(child, playerId) 
					end 
				end 
			end
		end

		local conn = character.ChildAdded:Connect(onToolAdded)
		table.insert(HideWeights.Connections, conn)
	end

	if plr.Character then 
		onCharacterAdded(plr.Character) 
	end

	local conn = plr.CharacterAdded:Connect(onCharacterAdded)
	table.insert(HideWeights.Connections, conn)

	local function setupBackpack()
		local backpack = plr:FindFirstChild("Backpack")
		if backpack then
			if isSelf then
				if HideWeights.SelfHided then 
					for _, child in backpack:GetChildren() do 
						if child:IsA("Tool") and not IsExcluded(child) then 
							HideWeight(child, playerId) 
						end 
					end 
				end
			else
				if HideWeights.OtherHided then 
					for _, child in backpack:GetChildren() do 
						if child:IsA("Tool") and not IsExcluded(child) then 
							HideWeight(child, playerId) 
						end 
					end 
				end
			end

			local conn2 = backpack.ChildAdded:Connect(onToolAdded)
			table.insert(HideWeights.Connections, conn2)
		else
			local conn3 = plr.ChildAdded:Connect(function(child)
				if child.Name == "Backpack" then 
					setupBackpack() 
					conn3:Disconnect() 
				end
			end)
			table.insert(HideWeights.Connections, conn3)
		end
	end

	setupBackpack()
end

local function HideSelfWeights()
	if HideWeights.SelfHided then return end
	HideWeights.SelfHided = true
	HideAllPlayerWeights(Players.LocalPlayer)
	SetupListeners(Players.LocalPlayer, true)
end

local function ShowSelfWeights()
	if not HideWeights.SelfHided then return end
	HideWeights.SelfHided = false
	ShowAllPlayerWeights(Players.LocalPlayer)
end

local function HideOtherWeights()
	if HideWeights.OtherHided then return end
	HideWeights.OtherHided = true

	for _, plr in Players:GetPlayers() do 
		if plr ~= Players.LocalPlayer then 
			HideAllPlayerWeights(plr) 
			SetupListeners(plr, false) 
		end 
	end

	local conn = Players.PlayerAdded:Connect(function(plr)
		if plr ~= Players.LocalPlayer then 
			HideAllPlayerWeights(plr) 
			SetupListeners(plr, false) 
		end 
	end)
	table.insert(HideWeights.Connections, conn)
end

local function ShowOtherWeights()
	if not HideWeights.OtherHided then return end
	HideWeights.OtherHided = false

	for _, plr in Players:GetPlayers() do 
		if plr ~= Players.LocalPlayer then 
			ShowAllPlayerWeights(plr) 
		end 
	end
end

function HideWeights:Init()
	local hideSelf = LocalData.Data.Settings.hidemyweight
	local hideOther = LocalData.Data.Settings.hideotherweight

	if hideSelf then HideSelfWeights() end
	if hideOther then HideOtherWeights() end

	local hideSelfRemote = Settings:FindFirstChild("hideself")
	if hideSelfRemote then
		local conn = hideSelfRemote.OnClientEvent:Connect(function(value)
			if value then HideSelfWeights() else ShowSelfWeights() end
		end)
		table.insert(HideWeights.Connections, conn)
	end

	local hideOtherRemote = Settings:FindFirstChild("hideother")
	if hideOtherRemote then
		local conn = hideOtherRemote.OnClientEvent:Connect(function(value)
			if value then HideOtherWeights() else ShowOtherWeights() end
		end)
		table.insert(HideWeights.Connections, conn)
	end
end

function HideWeights:Stop()
	for _, conn in pairs(HideWeights.Connections) do 
		conn:Disconnect() 
	end

	HideWeights.Connections = {}
	ShowSelfWeights()
	ShowOtherWeights()
	HideWeights.SelfHided = false
	HideWeights.OtherHided = false
	HideWeights.ItemsCache = {}
end

return HideWeights