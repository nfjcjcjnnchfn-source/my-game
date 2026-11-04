local dataStoreService = game:GetService("DataStoreService")
local messagingService = game:GetService("MessagingService")
local httpService = game:GetService("HttpService")
local replicatedStorage = game:GetService("ReplicatedStorage")
local serverStorage = game:GetService("ServerStorage")
local players = game:GetService("Players")
local workspaceService = game:GetService("Workspace")

local devId = 11472380785
local saveCooldown = 5
local loadCooldown = 3
local voteGap = 0.2
local nameMinLength = 3
local nameMaxLength = 40
local topic = "PublicMapsTopic_v1"
local indexKey = "__index__"
local modelPrefix = "Map"
local stashName = "MapStash"
local chunkSize = 512
local frameBudget = 0.006
local templateScanDepth = 6
local maxTries = 5
local maxKeyLength = 50
local blobChunkBytes = 900000
local reconcileInterval = 20
local freshWindow = 90
local tombstoneTtl = 60 * 60 * 24 * 30
local workerCount = 4
local formatVersion = 6
local requestType = Enum.DataStoreRequestType

local mapStore = dataStoreService:GetDataStore("PublicMaps_v1")
local voteStore = dataStoreService:GetDataStore("PublicMapVotes_v1")
local localStore = dataStoreService:GetDataStore("LocalMaps_v1")

local function ensure(parent, className, name)
	local found = parent:FindFirstChild(name)
	if found then
		return found
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = parent
	return created
end

local remotes = ensure(replicatedStorage, "Folder", "Remotes")
local mapsSync = ensure(remotes, "RemoteEvent", "MapsSync")
local mapAction = ensure(remotes, "RemoteFunction", "MapAction")

local serverId = httpService:GenerateGUID(false)
local isPrivate = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0
local privateOwner = game.PrivateServerOwnerId

local inFlight = 0

local function background(fn, ...)
	inFlight += 1
	task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[maps] " .. tostring(err))
		end
		inFlight -= 1
	end, ...)
end

local function waitBudget(kind)
	local deadline = os.clock() + 8
	while dataStoreService:GetRequestBudgetForRequestType(kind) <= 0 and os.clock() < deadline do
		task.wait(0.25)
	end
end

local function attempt(kind, fn)
	local delay = 0.25
	for try = 1, maxTries do
		waitBudget(kind)
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		local message = tostring(result)
		if try == maxTries or string.find(message, "403", 1, true) or string.find(message, "too long", 1, true) then
			warn("[maps] " .. message)
			break
		end
		task.wait(delay)
		delay = math.min(delay * 2, 4)
	end
	return false, nil
end

local function validKey(key)
	if #key > maxKeyLength then
		warn("[maps] key too long: " .. key)
		return false
	end
	return true
end

local function storeGet(store, key)
	if not validKey(key) then
		return false, nil
	end
	return attempt(requestType.GetAsync, function()
		return store:GetAsync(key)
	end)
end

local function storeSet(store, key, value)
	if not validKey(key) then
		return false
	end
	return (attempt(requestType.SetIncrementAsync, function()
		store:SetAsync(key, value)
	end))
end

local function storeUpdate(store, key, transform)
	if not validKey(key) then
		return false, nil
	end
	return attempt(requestType.UpdateAsync, function()
		return store:UpdateAsync(key, transform)
	end)
end

local function storeRemove(store, key)
	if not validKey(key) then
		return false
	end
	return (attempt(requestType.SetIncrementAsync, function()
		store:RemoveAsync(key)
	end))
end

local function parallel(items, limit, fn)
	local count = #items
	if count == 0 then
		return
	end
	local caller = coroutine.running()
	local cursor = 0
	local running = math.min(limit, count)
	local function worker()
		while true do
			cursor += 1
			local position = cursor
			if position > count then
				break
			end
			local ok, err = pcall(fn, items[position])
			if not ok then
				warn("[maps] " .. tostring(err))
			end
		end
		running -= 1
		if running == 0 then
			task.spawn(caller)
		end
	end
	for _ = 1, running do
		task.defer(worker)
	end
	coroutine.yield()
end

local function shortId()
	local raw = string.gsub(httpService:GenerateGUID(false), "-", "")
	return string.lower(string.sub(raw, 1, 16))
end

local function chunkKey(baseKey, position)
	return baseKey .. "_c" .. position
end

local function writeBlob(store, baseKey, value)
	local ok, encoded = pcall(httpService.JSONEncode, httpService, value)
	if not ok or type(encoded) ~= "string" or encoded == "" then
		return nil
	end
	local total = math.ceil(#encoded / blobChunkBytes)
	if not validKey(chunkKey(baseKey, total)) then
		return nil
	end
	for position = 1, total do
		local piece = string.sub(encoded, (position - 1) * blobChunkBytes + 1, position * blobChunkBytes)
		if not storeSet(store, chunkKey(baseKey, position), { p = piece }) then
			return nil
		end
	end
	return total
end

local function readBlob(store, baseKey, total)
	if type(total) ~= "number" or total < 1 then
		return nil
	end
	local pieces = table.create(total)
	for position = 1, total do
		local ok, chunk = storeGet(store, chunkKey(baseKey, position))
		if not ok or type(chunk) ~= "table" or type(chunk.p) ~= "string" then
			return nil
		end
		pieces[position] = chunk.p
	end
	local ok, value = pcall(httpService.JSONDecode, httpService, table.concat(pieces))
	if ok and type(value) == "table" then
		return value
	end
	return nil
end

local function removeBlob(store, baseKey, total)
	if type(total) ~= "number" then
		return
	end
	for position = 1, total do
		storeRemove(store, chunkKey(baseKey, position))
	end
end

local hexOfByte = table.create(256)
for value = 0, 255 do
	hexOfByte[value] = string.format("%02X", value)
end

local nibbleOfChar = {}
for value = 0, 9 do
	nibbleOfChar[48 + value] = value
end
for value = 0, 5 do
	nibbleOfChar[65 + value] = 10 + value
	nibbleOfChar[97 + value] = 10 + value
end

local materialByName = {}
for _, item in ipairs(Enum.Material:GetEnumItems()) do
	materialByName[item.Name] = item
end

local function hashString(text)
	local hash = 5381
	local length = #text
	local position = 1
	while position <= length do
		local stop = math.min(position + 199, length)
		local bytes = { string.byte(text, position, stop) }
		for k = 1, #bytes do
			hash = (hash * 33 + bytes[k]) % 4294967291
		end
		position = stop + 1
	end
	return hash
end

local function hasMapPrefix(name)
	return string.sub(name, 1, #modelPrefix) == modelPrefix
end

local containerNames = table.freeze({
	Map = true,
	Maps = true,
	MapLibrary = true,
	MapsLibrary = true,
	Library = true,
	Templates = true,
	[stashName] = true,
})

local function isMapModelName(name)
	return not containerNames[name] and hasMapPrefix(name)
end

local function getMapFolder()
	local primary = workspaceService:FindFirstChild("Map")
	if primary and primary:FindFirstChild("Save") then
		return primary
	end
	local secondary = workspaceService:FindFirstChild("Maps")
	if secondary and secondary:FindFirstChild("Save") then
		return secondary
	end
	return primary or secondary
end

local function getSaveFolder()
	local mapFolder = getMapFolder()
	return mapFolder and mapFolder:FindFirstChild("Save")
end

local indexCache = setmetatable({}, { __mode = "k" })
local pathCache = setmetatable({}, { __mode = "k" })
local modelsCache = nil
local legacyCache = nil
local watchedFolder = nil
local watchConnections = {}

local function clearCache()
	table.clear(indexCache)
	table.clear(pathCache)
	modelsCache = nil
	legacyCache = nil
end

local function watchSaveFolder(save)
	if watchedFolder == save then
		return
	end
	for _, connection in ipairs(watchConnections) do
		connection:Disconnect()
	end
	table.clear(watchConnections)
	watchedFolder = save
	clearCache()
	if save then
		table.insert(watchConnections, save.DescendantAdded:Connect(clearCache))
		table.insert(watchConnections, save.DescendantRemoving:Connect(clearCache))
	end
end

local function getModels()
	local save = getSaveFolder()
	watchSaveFolder(save)
	if not save then
		return {}
	end
	if modelsCache then
		return modelsCache
	end
	local prefixed = {}
	local fallback = {}
	for _, child in ipairs(save:GetChildren()) do
		if child:IsA("Model") then
			fallback[#fallback + 1] = child
			if isMapModelName(child.Name) then
				prefixed[#prefixed + 1] = child
			end
		end
	end
	local list = #prefixed > 0 and prefixed or fallback
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	modelsCache = list
	return list
end

local function snap(value)
	return math.floor(value * 20 + 0.5)
end

local function buildIndex(root)
	local pivot = root:IsA("Model") and root:GetPivot() or CFrame.identity
	local pathOf = {}
	local entries = {}
	for _, instance in ipairs(root:GetDescendants()) do
		local parentPath = pathOf[instance.Parent]
		local path = parentPath and (parentPath .. "/" .. instance.Name) or instance.Name
		pathOf[instance] = path
		if instance:IsA("BasePart") then
			local offset = pivot:PointToObjectSpace(instance.Position)
			local size = instance.Size
			entries[#entries + 1] = {
				key = string.format(
					"%s|%d,%d,%d|%d,%d,%d",
					path,
					snap(offset.X),
					snap(offset.Y),
					snap(offset.Z),
					snap(size.X),
					snap(size.Y),
					snap(size.Z)
				),
				part = instance,
			}
		end
	end
	table.sort(entries, function(a, b)
		return a.key < b.key
	end)
	local total = #entries
	local parts = table.create(total)
	local hashes = table.create(total)
	local byHash = {}
	for position, entry in ipairs(entries) do
		local hash = string.format("%08X", hashString(entry.key))
		parts[position] = entry.part
		hashes[position] = hash
		local bucket = byHash[hash]
		if bucket then
			bucket[#bucket + 1] = entry.part
		else
			byHash[hash] = { entry.part }
		end
	end
	local hashBlob = table.concat(hashes)
	return {
		parts = parts,
		byHash = byHash,
		hashBlob = hashBlob,
		n = total,
		sig = tostring(total) .. ":" .. tostring(hashString(hashBlob)),
	}
end

local function getIndex(model)
	local cached = indexCache[model]
	if cached then
		return cached
	end
	local index = buildIndex(model)
	indexCache[model] = index
	return index
end

local function buildPathIndex(root)
	local parts = {}
	local keys = {}
	local byKey = {}
	local pathOf = {}
	local counters = {}
	local total = 0
	for _, instance in ipairs(root:GetDescendants()) do
		local parent = instance.Parent
		local byName = counters[parent]
		if not byName then
			byName = {}
			counters[parent] = byName
		end
		local name = instance.Name
		local order = (byName[name] or 0) + 1
		byName[name] = order
		local parentPath = pathOf[parent]
		local path = parentPath and (parentPath .. "/" .. name .. "#" .. order) or (name .. "#" .. order)
		pathOf[instance] = path
		if instance:IsA("BasePart") then
			total += 1
			parts[total] = instance
			keys[total] = path
			byKey[path] = instance
		end
	end
	return { parts = parts, keys = keys, byKey = byKey, n = total }
end

local function getPathIndex(model)
	local cached = pathCache[model]
	if cached then
		return cached
	end
	local index = buildPathIndex(model)
	pathCache[model] = index
	return index
end

local function getPathSignature(index)
	local signature = index.sig
	if not signature then
		signature = tostring(index.n) .. ":" .. tostring(hashString(table.concat(index.keys, "\n")))
		index.sig = signature
	end
	return signature
end

local function getLegacyIndex()
	if legacyCache then
		return legacyCache
	end
	local save = getSaveFolder()
	if not save then
		return nil
	end
	legacyCache = buildPathIndex(save)
	return legacyCache
end

local templateIndex = nil

local function scanTemplates(container, out, depth, anyName)
	if depth > templateScanDepth then
		return
	end
	for _, child in ipairs(container:GetChildren()) do
		local isContainer = containerNames[child.Name] == true
		if child:IsA("Model") and not isContainer and (anyName or hasMapPrefix(child.Name)) then
			if not out[child.Name] then
				out[child.Name] = child
			end
		elseif child:IsA("Model") or child:IsA("Folder") or child:IsA("Configuration") then
			scanTemplates(child, out, depth + 1, anyName or isContainer)
		end
	end
end

local function getTemplates()
	if templateIndex then
		return templateIndex
	end
	local out = {}
	scanTemplates(serverStorage, out, 1, false)
	local mapFolder = getMapFolder()
	local save = getSaveFolder()
	if mapFolder then
		for _, child in ipairs(mapFolder:GetChildren()) do
			if child ~= save and (child:IsA("Folder") or child:IsA("Model")) then
				scanTemplates(child, out, 2, containerNames[child.Name] == true)
			end
		end
	end
	templateIndex = out
	return out
end

serverStorage.DescendantAdded:Connect(function()
	templateIndex = nil
end)
serverStorage.DescendantRemoving:Connect(function()
	templateIndex = nil
end)

local function getStash()
	local stash = serverStorage:FindFirstChild(stashName)
	if not stash then
		stash = Instance.new("Folder")
		stash.Name = stashName
		stash.Parent = serverStorage
	end
	return stash
end

local function captureModel(model)
	local index = getIndex(model)
	local total = index.n
	if total == 0 then
		return nil
	end
	local parts = index.parts
	local colorBuffer = table.create(total)
	local materialBuffer = table.create(total)
	local materialNames = {}
	local materialIds = {}
	local transparency = {}
	local reflectance = {}
	local floor = math.floor
	local hex = hexOfByte
	local deadline = os.clock() + frameBudget

	for position = 1, total do
		local part = parts[position]
		local color = part.Color
		colorBuffer[position] = hex[floor(color.R * 255 + 0.5)] .. hex[floor(color.G * 255 + 0.5)] .. hex[floor(color.B * 255 + 0.5)]

		local materialName = part.Material.Name
		local materialId = materialIds[materialName]
		if not materialId then
			materialNames[#materialNames + 1] = materialName
			materialId = #materialNames
			materialIds[materialName] = materialId
		end
		materialBuffer[position] = hex[materialId]

		local alpha = part.Transparency
		if alpha ~= 0 then
			transparency[#transparency + 1] = position
			transparency[#transparency + 1] = alpha
		end

		local shine = part.Reflectance
		if shine ~= 0 then
			reflectance[#reflectance + 1] = position
			reflectance[#reflectance + 1] = shine
		end

		if position % chunkSize == 0 and os.clock() >= deadline then
			task.wait()
			deadline = os.clock() + frameBudget
		end
	end

	return {
		name = model.Name,
		n = total,
		sig = index.sig,
		h = index.hashBlob,
		c = table.concat(colorBuffer),
		mn = materialNames,
		mi = table.concat(materialBuffer),
		t = transparency,
		r = reflectance,
	}
end

local function captureCurrent()
	local groups = {}
	local total = 0
	for _, model in ipairs(getModels()) do
		local group = captureModel(model)
		if group then
			groups[#groups + 1] = group
			total += group.n
		end
	end
	if total == 0 then
		return nil
	end
	return { v = formatVersion, g = groups }
end

local function sparseToMap(list)
	if type(list) ~= "table" then
		return nil
	end
	local map = {}
	for position = 1, #list - 1, 2 do
		local key = tonumber(list[position])
		local value = tonumber(list[position + 1])
		if key and value then
			map[key] = value
		end
	end
	return map
end

local function planFor(model, group, version)
	if version >= 6 then
		local index = getIndex(model)
		if group.sig == index.sig then
			return { parts = index.parts, score = 1 }
		end
		local hashBlob = group.h
		if type(hashBlob) ~= "string" then
			return nil
		end
		local count = math.floor(#hashBlob / 8)
		if count == 0 then
			return nil
		end
		local byHash = index.byHash
		local mapped = table.create(count, false)
		local used = {}
		local hits = 0
		for position = 1, count do
			local offset = (position - 1) * 8
			local hash = string.sub(hashBlob, offset + 1, offset + 8)
			local bucket = byHash[hash]
			if bucket then
				local cursor = (used[hash] or 0) + 1
				local part = bucket[cursor]
				if part then
					used[hash] = cursor
					mapped[position] = part
					hits += 1
				end
			end
		end
		if hits == 0 then
			return nil
		end
		return { parts = mapped, score = hits / math.max(count, index.n) }
	end

	local index = getPathIndex(model)
	local keys = group.k
	if type(keys) == "string" and keys ~= "" then
		keys = string.split(keys, "\n")
	end
	if type(keys) == "table" then
		local mapped = table.create(#keys, false)
		local hits = 0
		for position, key in ipairs(keys) do
			local part = index.byKey[key]
			if part then
				mapped[position] = part
				hits += 1
			end
		end
		if hits == 0 then
			return nil
		end
		return { parts = mapped, score = hits / math.max(#keys, index.n) }
	end
	if group.sig then
		if group.sig == getPathSignature(index) then
			return { parts = index.parts, score = 1 }
		end
		return nil
	end
	if (tonumber(group.n) or 0) == index.n then
		return { parts = index.parts, score = 0.99 }
	end
	return nil
end

local function applyGroup(parts, group)
	if type(group) ~= "table" or type(group.c) ~= "string" then
		return 0
	end
	local blob = group.c
	local available = math.floor(#blob / 6)
	local count = math.min(tonumber(group.n) or available, available)
	if count <= 0 then
		return 0
	end

	local materialNames = type(group.mn) == "table" and group.mn or nil
	local materialBlob = type(group.mi) == "string" and group.mi or nil
	local transparencyMap = sparseToMap(group.t)
	local reflectanceMap = sparseToMap(group.r)

	local byteOf = string.byte
	local nibble = nibbleOfChar
	local fromRGB = Color3.fromRGB
	local applied = 0
	local deadline = os.clock() + frameBudget

	for position = 1, count do
		local target = parts[position]
		if target and target.Parent then
			local offset = (position - 1) * 6
			local c1, c2, c3, c4, c5, c6 = byteOf(blob, offset + 1, offset + 6)
			local n1, n2, n3, n4, n5, n6 = nibble[c1], nibble[c2], nibble[c3], nibble[c4], nibble[c5], nibble[c6]
			if n1 and n2 and n3 and n4 and n5 and n6 then
				local color = fromRGB(n1 * 16 + n2, n3 * 16 + n4, n5 * 16 + n6)
				if target.Color ~= color then
					target.Color = color
				end
				applied += 1
			end

			if materialNames and materialBlob then
				local materialOffset = (position - 1) * 2
				local d1, d2 = byteOf(materialBlob, materialOffset + 1, materialOffset + 2)
				local h1, h2 = nibble[d1], nibble[d2]
				if h1 and h2 then
					local materialName = materialNames[h1 * 16 + h2]
					local material = materialName and materialByName[materialName]
					if material and target.Material ~= material then
						target.Material = material
					end
				end
			end

			if transparencyMap then
				local value = transparencyMap[position] or 0
				if target.Transparency ~= value then
					target.Transparency = value
				end
			end

			if reflectanceMap then
				local value = reflectanceMap[position] or 0
				if target.Reflectance ~= value then
					target.Reflectance = value
				end
			end
		end

		if position % chunkSize == 0 and os.clock() >= deadline then
			task.wait()
			deadline = os.clock() + frameBudget
		end
	end

	return applied
end

local function resolveTargets(groups, version)
	local save = getSaveFolder()
	if not save then
		return nil
	end

	local positional = getModels()
	local existing = {}
	for _, child in ipairs(save:GetChildren()) do
		if child:IsA("Model") and not existing[child.Name] then
			existing[child.Name] = child
		end
	end

	local templates = getTemplates()
	local plans = {}
	local clones = {}
	local keep = {}
	local resolved = 0

	for position, group in ipairs(groups) do
		local name = group.name
		local chosen
		if type(name) ~= "string" or name == "" then
			local candidate = positional[position]
			if candidate and not keep[candidate] then
				keep[candidate] = true
				local plan = planFor(candidate, group, version)
				if plan then
					chosen = plan.parts
				end
			end
		else
			local current = existing[name]
			if current and keep[current] then
				current = nil
			end
			local currentPlan = current and planFor(current, group, version)
			if currentPlan and currentPlan.score >= 0.999 then
				keep[current] = true
				chosen = currentPlan.parts
			else
				local source = templates[name]
				local clone = source and source:Clone()
				local clonePlan = clone and planFor(clone, group, version)
				if clonePlan and (not currentPlan or clonePlan.score > currentPlan.score) then
					clone.Name = name
					clones[#clones + 1] = clone
					chosen = clonePlan.parts
				else
					if clone then
						clone:Destroy()
					end
					if current then
						keep[current] = true
						if currentPlan then
							chosen = currentPlan.parts
						end
					end
				end
			end
		end
		if chosen then
			plans[position] = chosen
			resolved += 1
		end
	end

	if resolved == 0 then
		for _, clone in ipairs(clones) do
			clone:Destroy()
		end
		return nil
	end

	local stash = nil
	for _, child in ipairs(save:GetChildren()) do
		if child:IsA("Model") and not keep[child] then
			if templates[child.Name] then
				child:Destroy()
			else
				stash = stash or getStash()
				child.Parent = stash
			end
		end
	end
	for _, clone in ipairs(clones) do
		clone.Parent = save
	end
	clearCache()
	templateIndex = nil
	return plans
end

local function applyLegacyArray(data)
	local index = getLegacyIndex()
	if not index then
		return false
	end
	local byKey = index.byKey
	local applied = 0
	local deadline = os.clock() + frameBudget

	for position, record in ipairs(data) do
		if type(record) == "table" and type(record.k) == "string" then
			local target = byKey[record.k]
			if target then
				if type(record.c) == "string" and #record.c >= 6 then
					local r = tonumber(string.sub(record.c, 1, 2), 16)
					local g = tonumber(string.sub(record.c, 3, 4), 16)
					local b = tonumber(string.sub(record.c, 5, 6), 16)
					if r and g and b then
						local color = Color3.fromRGB(r, g, b)
						if target.Color ~= color then
							target.Color = color
						end
						applied += 1
					end
				end
				local material = type(record.m) == "string" and materialByName[record.m]
				if material and target.Material ~= material then
					target.Material = material
				end
				local alpha = tonumber(record.t)
				if alpha and target.Transparency ~= alpha then
					target.Transparency = alpha
				end
				local shine = tonumber(record.r)
				if shine and target.Reflectance ~= shine then
					target.Reflectance = shine
				end
			end
		end
		if position % chunkSize == 0 and os.clock() >= deadline then
			task.wait()
			deadline = os.clock() + frameBudget
		end
	end

	return applied > 0
end

local function applyData(data)
	if type(data) ~= "table" then
		return false
	end
	local version = tonumber(data.v)
	if type(data.g) == "table" and version and version >= 2 and version <= formatVersion then
		local groups = data.g
		local plans = resolveTargets(groups, version)
		if not plans then
			return false
		end
		local applied = 0
		for position, group in ipairs(groups) do
			local parts = plans[position]
			if parts then
				applied += applyGroup(parts, group)
			end
		end
		return applied > 0
	end
	return applyLegacyArray(data)
end

local applying = false

local function applyToCurrent(data)
	if applying then
		return false
	end
	applying = true
	local ok, result = pcall(applyData, data)
	applying = false
	if not ok then
		warn("[maps] " .. tostring(result))
		return false
	end
	return result == true
end

local function canLocal(player)
	return player.UserId == devId or (isPrivate and player.UserId == privateOwner)
end

local function permsFor(player)
	local isPrivateOwner = isPrivate and player.UserId == privateOwner
	local isDevPlayer = player.UserId == devId
	return {
		isDev = isDevPlayer,
		isPrivate = isPrivate,
		isPrivateOwner = isPrivateOwner,
		canSaveLocal = isDevPlayer or isPrivateOwner,
		canPublicLoad = isDevPlayer or isPrivateOwner,
		canManagePublic = isDevPlayer,
	}
end

local function today()
	local stamp = os.date("!*t")
	return string.format("%d.%02d.%d", stamp.day, stamp.month, stamp.year), os.time(), DateTime.now().UnixTimestampMillis
end

local function orderOf(meta)
	return tonumber(meta.uploadedMs) or (tonumber(meta.uploadedRaw) or 0) * 1000
end

local function cleanText(value, limit)
	if type(value) ~= "string" then
		return nil
	end
	local text = string.match(value, "^%s*(.-)%s*$")
	text = string.gsub(text, "%c", "")
	local length = utf8.len(text)
	if not length then
		return nil
	end
	if length > limit then
		text = string.sub(text, 1, utf8.offset(text, limit + 1) - 1)
	end
	return text
end

local function validName(name)
	return name ~= nil and (utf8.len(name) or 0) >= nameMinLength
end

local cooldowns = { save = {}, localSave = {}, load = {}, vote = {} }

local function onCooldown(kind, userId)
	return (cooldowns[kind][userId] or 0) > os.clock()
end

local function setCooldown(kind, userId, seconds)
	cooldowns[kind][userId] = os.clock() + seconds
end

local ownerCache = {}

local function resolveOwner(name)
	if type(name) ~= "string" or not string.match(name, "^[%w_]+$") or #name < 3 or #name > 20 then
		return nil
	end
	local key = string.lower(name)
	local cached = ownerCache[key]
	if cached and (cached.id or cached.expires > os.clock()) then
		return cached.id
	end
	for _, other in ipairs(players:GetPlayers()) do
		if string.lower(other.Name) == key then
			ownerCache[key] = { id = other.UserId }
			return other.UserId
		end
	end
	local ok, userId = pcall(players.GetUserIdFromNameAsync, players, name)
	if ok and userId then
		ownerCache[key] = { id = userId }
		return userId
	end
	ownerCache[key] = { expires = os.clock() + 30 }
	return nil
end

local publicMaps = {}
local sessionDead = {}
local freshUntil = {}
local booted = false

local function makeRecord(id, meta)
	return {
		id = id,
		name = meta.name,
		owner = meta.owner,
		uploaded = meta.uploaded,
		uploadedRaw = meta.uploadedRaw,
		uploadedMs = orderOf(meta),
		parts = meta.parts,
		likes = tonumber(meta.likes) or 0,
		dislikes = tonumber(meta.dislikes) or 0,
		voters = {},
		colors = type(meta.colors) == "table" and meta.colors or nil,
	}
end

local function metaOf(record)
	return {
		name = record.name,
		owner = record.owner,
		uploaded = record.uploaded,
		uploadedRaw = record.uploadedRaw,
		uploadedMs = record.uploadedMs,
		parts = record.parts,
	}
end

local function toClient(record, userId)
	return {
		id = record.id,
		name = record.name,
		owner = record.owner,
		uploaded = record.uploaded,
		uploadedRaw = record.uploadedRaw,
		uploadedMs = record.uploadedMs,
		likes = record.likes,
		dislikes = record.dislikes,
		myVote = tonumber(record.voters[tostring(userId)]) or 0,
	}
end

local function publicList(userId)
	local list = {}
	for _, record in pairs(publicMaps) do
		list[#list + 1] = toClient(record, userId)
	end
	table.sort(list, function(a, b)
		if a.uploadedMs ~= b.uploadedMs then
			return a.uploadedMs < b.uploadedMs
		end
		return a.id < b.id
	end)
	return list
end

local function fireAll(payload)
	mapsSync:FireAllClients(payload)
end

local function fireAdd(record)
	for _, other in ipairs(players:GetPlayers()) do
		mapsSync:FireClient(other, { action = "add", map = toClient(record, other.UserId) })
	end
end

local function addRecord(record)
	publicMaps[record.id] = record
	freshUntil[record.id] = os.clock() + freshWindow
	fireAdd(record)
end

local function dropRecord(id)
	if publicMaps[id] then
		publicMaps[id] = nil
		fireAll({ action = "remove", id = id })
	end
end

local function publish(payload)
	payload.origin = serverId
	background(function()
		for try = 1, 3 do
			if pcall(messagingService.PublishAsync, messagingService, topic, payload) then
				return
			end
			task.wait(try)
		end
	end)
end

local function normalizeIndex(raw)
	local index = { v = 2, maps = {}, dead = {} }
	if type(raw) ~= "table" then
		return index
	end
	if raw.v == 2 then
		if type(raw.maps) == "table" then
			index.maps = raw.maps
		end
		if type(raw.dead) == "table" then
			index.dead = raw.dead
		end
	end
	for _, id in ipairs(raw) do
		if type(id) == "string" and index.maps[id] == nil and not index.dead[id] then
			index.maps[id] = false
		end
	end
	return index
end

local function loadIndex()
	local ok, raw = storeGet(mapStore, indexKey)
	if not ok then
		return nil
	end
	return normalizeIndex(raw)
end

local function updateIndex(mutate)
	local ok = storeUpdate(mapStore, indexKey, function(old)
		local index = normalizeIndex(old)
		mutate(index)
		local now = os.time()
		for id, stamp in pairs(index.dead) do
			if type(stamp) ~= "number" or now - stamp > tombstoneTtl then
				index.dead[id] = nil
			end
		end
		return index
	end)
	return ok
end

local function loadVotes(record)
	local ok, votes = storeGet(voteStore, record.id)
	if ok and type(votes) == "table" then
		record.likes = tonumber(votes.likes) or 0
		record.dislikes = tonumber(votes.dislikes) or 0
		record.voters = type(votes.voters) == "table" and votes.voters or {}
	end
end

local function reconcile(index)
	local now = os.clock()
	local incoming = {}
	for id, meta in pairs(index.maps) do
		if not index.dead[id] and not sessionDead[id] then
			local record = publicMaps[id]
			if record then
				local fresh = (freshUntil[id] or 0) > now
				if not fresh and type(meta) == "table" and type(meta.name) == "string" and meta.name ~= record.name then
					record.name = meta.name
					fireAll({ action = "rename", id = id, name = record.name })
				end
			else
				incoming[#incoming + 1] = { id = id, meta = meta }
			end
		end
	end

	local stale = {}
	parallel(incoming, workerCount, function(item)
		local meta = item.meta
		if type(meta) ~= "table" then
			local ok, stored = storeGet(mapStore, item.id)
			if not ok then
				return
			end
			if type(stored) ~= "table" then
				stale[#stale + 1] = item.id
				return
			end
			meta = stored
			item.migrated = true
		end
		local record = makeRecord(item.id, meta)
		loadVotes(record)
		item.record = record
	end)

	table.sort(incoming, function(a, b)
		local left = a.record and a.record.uploadedMs or 0
		local right = b.record and b.record.uploadedMs or 0
		return left < right
	end)

	local migrate = {}
	local hasMigration = false
	for _, item in ipairs(incoming) do
		local record = item.record
		if record and not sessionDead[record.id] and not publicMaps[record.id] then
			addRecord(record)
			if item.migrated then
				migrate[record.id] = metaOf(record)
				hasMigration = true
			end
		end
	end

	now = os.clock()
	for id in pairs(publicMaps) do
		local fresh = (freshUntil[id] or 0) > now
		if index.dead[id] or (index.maps[id] == nil and not fresh) then
			dropRecord(id)
		end
	end

	if hasMigration or #stale > 0 then
		background(updateIndex, function(target)
			for id, meta in pairs(migrate) do
				if target.maps[id] == false then
					target.maps[id] = meta
				end
			end
			for _, id in ipairs(stale) do
				if target.maps[id] == false then
					target.maps[id] = nil
				end
			end
		end)
	end
end

local function scanOrphans(index)
	local ok, pages = pcall(mapStore.ListKeysAsync, mapStore, "", 100, "", true)
	if not ok or not pages then
		return
	end
	local found = {}
	for _ = 1, 20 do
		local okPage, items = pcall(pages.GetCurrentPage, pages)
		if not okPage or type(items) ~= "table" then
			break
		end
		for _, keyObject in ipairs(items) do
			local keyName = keyObject.KeyName
			if
				type(keyName) == "string"
				and keyName ~= indexKey
				and not string.find(keyName, "_c%d+$")
				and index.maps[keyName] == nil
				and not index.dead[keyName]
				and not sessionDead[keyName]
			then
				found[#found + 1] = keyName
			end
		end
		if pages.IsFinished or not pcall(pages.AdvanceToNextPageAsync, pages) then
			break
		end
	end
	if #found > 0 then
		updateIndex(function(target)
			for _, id in ipairs(found) do
				if target.maps[id] == nil and not target.dead[id] then
					target.maps[id] = false
				end
			end
		end)
	end
end

local colorsLoading = {}

local function getColors(id)
	local record = publicMaps[id]
	if not record then
		return nil
	end
	if record.colors then
		return record.colors
	end
	local waiting = colorsLoading[id]
	if waiting then
		table.insert(waiting, coroutine.running())
		return coroutine.yield()
	end
	waiting = {}
	colorsLoading[id] = waiting

	local data
	local total = record.parts
	if not total then
		local ok, meta = storeGet(mapStore, id)
		if ok and type(meta) == "table" then
			if type(meta.colors) == "table" then
				data = meta.colors
			else
				total = meta.parts
				record.parts = total
			end
		end
	end
	if not data and total then
		data = readBlob(mapStore, id, total)
	end
	record.colors = data

	colorsLoading[id] = nil
	for _, thread in ipairs(waiting) do
		task.spawn(thread, data)
	end
	return data
end

local function persistPublic(record)
	local id = record.id
	local total = writeBlob(mapStore, id, record.colors)
	local stored = total ~= nil
	if stored then
		record.parts = total
		stored = storeSet(mapStore, id, {
			id = id,
			name = record.name,
			owner = record.owner,
			uploaded = record.uploaded,
			uploadedRaw = record.uploadedRaw,
			uploadedMs = record.uploadedMs,
			parts = total,
		})
	end
	if stored and not sessionDead[id] then
		stored = updateIndex(function(index)
			if not index.dead[id] then
				index.maps[id] = metaOf(record)
			end
		end)
	end
	if not stored or sessionDead[id] then
		if not sessionDead[id] then
			sessionDead[id] = true
			dropRecord(id)
		end
		storeRemove(mapStore, id)
		removeBlob(mapStore, id, total)
		return
	end
	freshUntil[id] = os.clock() + freshWindow
	publish({
		action = "add",
		map = {
			id = id,
			name = record.name,
			owner = record.owner,
			uploaded = record.uploaded,
			uploadedRaw = record.uploadedRaw,
			uploadedMs = record.uploadedMs,
			parts = total,
		},
	})
end

local function commitVote(player, id, value)
	local record = publicMaps[id]
	if not record then
		return { ok = false }
	end
	local key = tostring(player.UserId)
	local ok, stored = storeUpdate(voteStore, id, function(old)
		if type(old) ~= "table" then
			old = { likes = 0, dislikes = 0, voters = {} }
		end
		old.voters = type(old.voters) == "table" and old.voters or {}
		old.likes = tonumber(old.likes) or 0
		old.dislikes = tonumber(old.dislikes) or 0
		local previous = tonumber(old.voters[key]) or 0
		if previous == value then
			return old
		end
		if previous == 1 then
			old.likes = math.max(0, old.likes - 1)
		elseif previous == -1 then
			old.dislikes = math.max(0, old.dislikes - 1)
		end
		if value == 1 then
			old.likes += 1
		elseif value == -1 then
			old.dislikes += 1
		end
		old.voters[key] = value ~= 0 and value or nil
		return old
	end)

	if not (ok and type(stored) == "table") then
		return { ok = false }
	end

	record.likes = tonumber(stored.likes) or 0
	record.dislikes = tonumber(stored.dislikes) or 0
	record.voters = type(stored.voters) == "table" and stored.voters or {}
	local mine = tonumber(record.voters[key]) or 0

	fireAll({ action = "vote", id = id, likes = record.likes, dislikes = record.dislikes, voterId = player.UserId })
	publish({ action = "vote", id = id, likes = record.likes, dislikes = record.dislikes, voterId = player.UserId, value = mine })

	return { ok = true, likes = record.likes, dislikes = record.dislikes, myVote = mine }
end

local localCache = {}
local localStale = {}
local localOps = {}
local localFlushing = {}
local localColors = {}
local localPending = {}

local function localKey(userId)
	return tostring(userId)
end

local function localBlobKey(userId, id)
	return tostring(userId) .. "_" .. id
end

local function normalizeLocal(raw)
	local data = type(raw) == "table" and raw or {}
	if type(data.maps) ~= "table" then
		data.maps = {}
	end
	return data
end

local function findLocal(data, id)
	for _, entry in ipairs(data.maps) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

local function removeEntries(maps, id)
	for position = #maps, 1, -1 do
		if maps[position].id == id then
			table.remove(maps, position)
		end
	end
end

local function applyOps(data, ops)
	if not ops then
		return data
	end
	for _, op in ipairs(ops) do
		if op.kind == "add" then
			local entry = findLocal(data, op.id)
			if entry then
				for key, value in pairs(op.entry) do
					entry[key] = value
				end
			else
				table.insert(data.maps, table.clone(op.entry))
			end
		elseif op.kind == "remove" then
			removeEntries(data.maps, op.id)
		elseif op.kind == "rename" then
			local entry = findLocal(data, op.id)
			if entry then
				entry.name = op.name
			end
		end
	end
	return data
end

local function overlayPending(userId, data)
	local pending = localPending[userId]
	if pending then
		for id, entry in pairs(pending) do
			if not entry.dead and not findLocal(data, id) then
				table.insert(data.maps, entry)
			end
		end
	end
	return data
end

local function colorsFor(userId)
	local bucket = localColors[userId]
	if not bucket then
		bucket = {}
		localColors[userId] = bucket
	end
	return bucket
end

local function loadLocal(userId)
	local cached = localCache[userId]
	if cached and not localStale[userId] then
		return cached
	end
	local ok, raw = storeGet(localStore, localKey(userId))
	if not ok then
		if cached then
			return cached
		end
		cached = overlayPending(userId, applyOps(normalizeLocal(nil), localOps[userId]))
		localCache[userId] = cached
		localStale[userId] = true
		return cached
	end
	local data = overlayPending(userId, applyOps(normalizeLocal(raw), localOps[userId]))
	localCache[userId] = data
	localStale[userId] = nil
	return data
end

local flushLocal

function flushLocal(userId)
	if localFlushing[userId] then
		return
	end
	local ops = localOps[userId]
	if not ops or #ops == 0 then
		return
	end
	localFlushing[userId] = true
	background(function()
		local failed = false
		while true do
			local batch = localOps[userId]
			if not batch or #batch == 0 then
				break
			end
			localOps[userId] = {}
			local ok, merged = storeUpdate(localStore, localKey(userId), function(old)
				return applyOps(normalizeLocal(old), batch)
			end)
			if ok and type(merged) == "table" then
				localCache[userId] = overlayPending(userId, applyOps(normalizeLocal(merged), localOps[userId]))
				localStale[userId] = nil
			else
				local rest = localOps[userId]
				table.move(rest, 1, #rest, #batch + 1, batch)
				localOps[userId] = batch
				failed = true
				break
			end
		end
		localFlushing[userId] = nil
		if failed then
			task.delay(5, flushLocal, userId)
		end
	end)
end

local function queueLocal(userId, op)
	local ops = localOps[userId]
	if not ops then
		ops = {}
		localOps[userId] = ops
	end
	ops[#ops + 1] = op
	local cached = localCache[userId]
	if cached then
		applyOps(cached, { op })
	end
	flushLocal(userId)
end

local function localList(player)
	local data = loadLocal(player.UserId)
	local list = table.create(#data.maps)
	for _, entry in ipairs(data.maps) do
		if not entry.dead then
			list[#list + 1] = {
				id = entry.id,
				name = entry.name,
				uploaded = entry.uploaded,
				uploadedMs = orderOf(entry),
			}
		end
	end
	table.sort(list, function(a, b)
		return a.uploadedMs < b.uploadedMs
	end)
	return list
end

local handlers = {}

function handlers.fetch(player)
	local deadline = os.clock() + 6
	while not booted and os.clock() < deadline do
		task.wait(0.1)
	end
	return {
		public = publicList(player.UserId),
		localMaps = canLocal(player) and localList(player) or {},
		perms = permsFor(player),
	}
end

function handlers.save(player, payload)
	local userId = player.UserId
	if userId ~= devId then
		return "denied"
	end
	if onCooldown("save", userId) then
		return "cooldown"
	end
	local name = cleanText(payload.name, nameMaxLength)
	if not validName(name) then
		return "shortname"
	end
	local owner = cleanText(payload.owner, 20)
	if not owner or not resolveOwner(owner) then
		return "badowner"
	end
	local colors = captureCurrent()
	if not colors then
		return "nomap"
	end
	setCooldown("save", userId, saveCooldown)

	local dateStr, raw, ms = today()
	local record = makeRecord(httpService:GenerateGUID(false), {
		name = name,
		owner = owner,
		uploaded = dateStr,
		uploadedRaw = raw,
		uploadedMs = ms,
	})
	record.colors = colors
	addRecord(record)
	background(persistPublic, record)
	return "ok"
end

function handlers.rename(player, payload)
	if player.UserId ~= devId then
		return "denied"
	end
	local id = payload.id
	local record = type(id) == "string" and publicMaps[id]
	if not record then
		return "denied"
	end
	local newName = cleanText(payload.name, nameMaxLength)
	if not validName(newName) then
		return "shortname"
	end
	record.name = newName
	freshUntil[id] = os.clock() + freshWindow
	fireAll({ action = "rename", id = id, name = newName })
	publish({ action = "rename", id = id, name = newName })
	background(function()
		updateIndex(function(index)
			local meta = index.maps[id]
			if type(meta) == "table" then
				meta.name = newName
			end
		end)
		storeUpdate(mapStore, id, function(old)
			if type(old) == "table" then
				old.name = newName
			end
			return old
		end)
	end)
	return "ok"
end

function handlers.delete(player, payload)
	if player.UserId ~= devId then
		return "denied"
	end
	local id = payload.id
	local record = type(id) == "string" and publicMaps[id]
	if not record then
		return "denied"
	end
	sessionDead[id] = true
	dropRecord(id)
	publish({ action = "remove", id = id })
	background(function()
		updateIndex(function(index)
			index.maps[id] = nil
			index.dead[id] = os.time()
		end)
		storeRemove(mapStore, id)
		storeRemove(voteStore, id)
		removeBlob(mapStore, id, record.parts)
	end)
	return "ok"
end

function handlers.vote(player, payload)
	if type(payload.id) ~= "string" then
		return { ok = false }
	end
	local userId = player.UserId
	local gap = (cooldowns.vote[userId] or 0) - os.clock()
	if gap > 0 then
		task.wait(gap)
	end
	cooldowns.vote[userId] = os.clock() + voteGap
	local raw = tonumber(payload.value) or 0
	local value = (raw == 1 and 1) or (raw == -1 and -1) or 0
	return commitVote(player, payload.id, value)
end

function handlers.loadPublic(player, payload)
	if not canLocal(player) then
		return "denied"
	end
	local userId = player.UserId
	if onCooldown("load", userId) then
		return "cooldown"
	end
	local id = payload.id
	if type(id) ~= "string" or not publicMaps[id] then
		return "denied"
	end
	setCooldown("load", userId, loadCooldown)
	local colors = getColors(id)
	if type(colors) ~= "table" then
		return "failed"
	end
	local ok = applyToCurrent(colors)
	setCooldown("load", userId, loadCooldown)
	return ok and "ok" or "failed"
end

function handlers.localSave(player, payload)
	if not canLocal(player) then
		return { ok = false, reason = "denied" }
	end
	local userId = player.UserId
	if onCooldown("localSave", userId) then
		return { ok = false, reason = "cooldown" }
	end
	local name = cleanText(payload.name, nameMaxLength)
	if not validName(name) then
		return { ok = false, reason = "shortname" }
	end
	local colors = captureCurrent()
	if not colors then
		return { ok = false, reason = "nomap" }
	end
	setCooldown("localSave", userId, saveCooldown)

	local id = shortId()
	local dateStr, raw, ms = today()
	local entry = { id = id, name = name, uploaded = dateStr, uploadedRaw = raw, uploadedMs = ms }

	local data = loadLocal(userId)
	table.insert(data.maps, entry)
	local pending = localPending[userId] or {}
	localPending[userId] = pending
	pending[id] = entry
	colorsFor(userId)[id] = colors

	background(function()
		local blobKey = localBlobKey(userId, id)
		local total = writeBlob(localStore, blobKey, colors)
		pending[id] = nil
		if entry.dead then
			removeBlob(localStore, blobKey, total)
			return
		end
		if not total then
			local cached = localCache[userId]
			if cached then
				removeEntries(cached.maps, id)
			end
			colorsFor(userId)[id] = nil
			local owner = players:GetPlayerByUserId(userId)
			if owner then
				mapsSync:FireClient(owner, { action = "localRemove", id = id })
			end
			return
		end
		entry.parts = total
		queueLocal(userId, {
			kind = "add",
			id = id,
			entry = {
				id = id,
				name = entry.name,
				uploaded = entry.uploaded,
				uploadedRaw = entry.uploadedRaw,
				uploadedMs = entry.uploadedMs,
				parts = total,
			},
		})
	end)

	return { ok = true, map = { id = id, name = name, uploaded = dateStr, uploadedMs = ms } }
end

function handlers.localRename(player, payload)
	if not canLocal(player) then
		return { ok = false, reason = "denied" }
	end
	local id = payload.id
	if type(id) ~= "string" then
		return { ok = false }
	end
	local newName = cleanText(payload.name, nameMaxLength)
	if not validName(newName) then
		return { ok = false, reason = "shortname" }
	end
	local userId = player.UserId
	local entry = findLocal(loadLocal(userId), id)
	if not entry then
		return { ok = false }
	end
	entry.name = newName
	queueLocal(userId, { kind = "rename", id = id, name = newName })
	return { ok = true }
end

function handlers.localDelete(player, payload)
	if not canLocal(player) then
		return { ok = false, reason = "denied" }
	end
	local id = payload.id
	if type(id) ~= "string" then
		return { ok = false }
	end
	local userId = player.UserId
	local entry = findLocal(loadLocal(userId), id)
	if not entry then
		return { ok = false }
	end
	entry.dead = true
	local pending = localPending[userId]
	if pending then
		pending[id] = nil
	end
	local bucket = localColors[userId]
	if bucket then
		bucket[id] = nil
	end
	queueLocal(userId, { kind = "remove", id = id })
	if entry.parts then
		background(removeBlob, localStore, localBlobKey(userId, id), entry.parts)
	end
	return { ok = true }
end

function handlers.localLoad(player, payload)
	if not canLocal(player) then
		return { ok = false, reason = "denied" }
	end
	local userId = player.UserId
	if onCooldown("load", userId) then
		return { ok = false, reason = "cooldown" }
	end
	local id = payload.id
	if type(id) ~= "string" then
		return { ok = false }
	end
	local entry = findLocal(loadLocal(userId), id)
	if not entry or entry.dead then
		return { ok = false }
	end
	setCooldown("load", userId, loadCooldown)

	local bucket = colorsFor(userId)
	local colors = bucket[id] or (type(entry.colors) == "table" and entry.colors) or nil
	if not colors then
		colors = readBlob(localStore, localBlobKey(userId, id), entry.parts)
		bucket[id] = colors
	end
	if type(colors) ~= "table" then
		return { ok = false }
	end

	local ok = applyToCurrent(colors)
	setCooldown("load", userId, loadCooldown)
	return { ok = ok }
end

mapAction.OnServerInvoke = function(player, payload)
	if type(payload) ~= "table" then
		return nil
	end
	local handler = handlers[payload.type]
	if type(handler) ~= "function" then
		return nil
	end
	local ok, result = pcall(handler, player, payload)
	if not ok then
		warn("[maps] " .. tostring(payload.type) .. ": " .. tostring(result))
		return nil
	end
	return result
end

local remoteHandlers = {}

function remoteHandlers.add(payload)
	local meta = payload.map
	if type(meta) ~= "table" or type(meta.id) ~= "string" then
		return
	end
	if sessionDead[meta.id] or publicMaps[meta.id] then
		return
	end
	addRecord(makeRecord(meta.id, meta))
end

function remoteHandlers.vote(payload)
	local record = publicMaps[payload.id]
	if not record then
		return
	end
	record.likes = tonumber(payload.likes) or 0
	record.dislikes = tonumber(payload.dislikes) or 0
	if payload.voterId then
		local value = tonumber(payload.value) or 0
		record.voters[tostring(payload.voterId)] = value ~= 0 and value or nil
	end
	fireAll({
		action = "vote",
		id = payload.id,
		likes = record.likes,
		dislikes = record.dislikes,
		voterId = payload.voterId,
	})
end

function remoteHandlers.rename(payload)
	local record = publicMaps[payload.id]
	if record and type(payload.name) == "string" then
		record.name = payload.name
		freshUntil[payload.id] = os.clock() + freshWindow
		fireAll({ action = "rename", id = payload.id, name = payload.name })
	end
end

function remoteHandlers.remove(payload)
	if type(payload.id) ~= "string" then
		return
	end
	sessionDead[payload.id] = true
	dropRecord(payload.id)
end

local function onMessage(message)
	local data = message.Data
	if type(data) ~= "table" or data.origin == serverId then
		return
	end
	local handler = remoteHandlers[data.action]
	if handler then
		local ok, err = pcall(handler, data)
		if not ok then
			warn("[maps] " .. tostring(err))
		end
	end
end

task.spawn(function()
	for try = 1, 6 do
		if pcall(messagingService.SubscribeAsync, messagingService, topic, onMessage) then
			return
		end
		task.wait(try * 2)
	end
end)

players.PlayerAdded:Connect(function(player)
	local userId = player.UserId
	local ops = localOps[userId]
	if not localFlushing[userId] and not (ops and #ops > 0) then
		localStale[userId] = true
	end
end)

players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	for _, bucket in pairs(cooldowns) do
		bucket[userId] = nil
	end
	flushLocal(userId)
	task.delay(60, function()
		if players:GetPlayerByUserId(userId) or localFlushing[userId] then
			return
		end
		local ops = localOps[userId]
		local pending = localPending[userId]
		if (ops and #ops > 0) or (pending and next(pending)) then
			return
		end
		localCache[userId] = nil
		localStale[userId] = nil
		localOps[userId] = nil
		localColors[userId] = nil
		localPending[userId] = nil
	end)
end)

game:BindToClose(function()
	for userId, ops in pairs(localOps) do
		if #ops > 0 then
			flushLocal(userId)
		end
	end
	local deadline = os.clock() + 25
	while inFlight > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

task.spawn(function()
	getModels()
	getTemplates()
	local index = loadIndex()
	if index then
		reconcile(index)
	end
	booted = true
	if index then
		task.spawn(scanOrphans, index)
	end
	while true do
		task.wait(reconcileInterval)
		local fresh = loadIndex()
		if fresh then
			local ok, err = pcall(reconcile, fresh)
			if not ok then
				warn("[maps] " .. tostring(err))
			end
		end
	end
end)