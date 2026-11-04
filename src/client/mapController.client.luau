local players = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")
local tweenService = game:GetService("TweenService")

local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local main = playerGui:WaitForChild("Main")

local modules = replicatedStorage:WaitForChild("UIModules")
local mapConfig = require(modules:WaitForChild("mapConfig"))
local fxButton = require(modules:WaitForChild("fxButton"))

local defaults = {
	loadCooldown = 3,
	warningDuration = 2,
	nameMinLength = 3,
	nameMaxLength = 40,
	searchDebounce = 0.08,
	cardTweenTime = 0.22,
	cardStagger = 0.03,
	cardStaggerCap = 0.35,
	cardStartScale = 0.88,
	remoteTimeout = 8,
	fetchRetries = 3,
	warningColor = Color3.fromRGB(220, 70, 70),
	nameWarning = "Name must contain at least 3 characters.",
	ownerWarning = "Enter valid username.",
	failWarning = "Something went wrong, please, try again.",
	loadWarning = "This map could not be loaded.",
}

local cfg = setmetatable({}, {
	__index = function(_, key)
		local value = mapConfig[key]
		if value == nil then
			value = defaults[key]
		end
		return value
	end,
})

local msf = main:WaitForChild("MSF")
local publicFrame = msf:WaitForChild("Public")
local pmaps = publicFrame:WaitForChild("PMaps")
local publicAdd = publicFrame:WaitForChild("Add")
local publicAddName = publicFrame:WaitForChild("AddName")
local publicAddOwner = publicFrame:WaitForChild("AddOwner")
local searchBox = publicFrame:WaitForChild("Search")
local privateFrame = publicFrame:WaitForChild("Private")
local infoLabel = privateFrame:WaitForChild("Info")
local saveFrame = privateFrame:WaitForChild("Save")
local savedMaps = saveFrame:WaitForChild("Maps")
local localAdd = saveFrame:WaitForChild("Add")
local localAddName = saveFrame:WaitForChild("AddName")

local defaultAddImage = {
	[publicAdd] = publicAdd.Image,
	[localAdd] = localAdd.Image,
}

local votes = table.freeze({ up = 1, down = -1, none = 0 })

local mapsSync
local mapAction
local ready = false

local perms = {
	managePublic = player.UserId == cfg.allowedUserId,
	saveLocal = player.UserId == cfg.allowedUserId,
	loadPublic = player.UserId == cfg.allowedUserId,
}

local cards = { public = {}, private = {} }
local templates = {}
local loadHandles = {}
local syncQueue = {}
local removedIds = {}
local resortPending = {}
local editing = { public = nil, private = nil }
local busy = { public = false, private = false }
local cooldownActive = false
local flushScheduled = false
local arrival = 0
local searchToken = 0

local buildCard
local applySearch

local lookupCache = setmetatable({}, { __mode = "k" })

local function grab(frame, name)
	local cache = lookupCache[frame]
	if not cache then
		cache = {}
		lookupCache[frame] = cache
	end
	local hit = cache[name]
	if hit == nil then
		hit = frame:FindFirstChild(name, true) or false
		cache[name] = hit
	end
	return hit or nil
end

local function writeFields(frame, fields)
	for name, value in pairs(fields) do
		local node = grab(frame, name)
		if node then
			if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
				node.Text = value
			elseif node:IsA("StringValue") then
				node.Value = value
			elseif node:IsA("NumberValue") or node:IsA("IntValue") then
				node.Value = tonumber(value) or 0
			end
		end
	end
end

local function writeCount(frame, labelName, prefix, amount)
	local label = grab(frame, labelName)
	if not label then
		return
	end
	label.Text = prefix .. tostring(amount)
	local valueObject = label:FindFirstChild("Count")
	if valueObject then
		valueObject.Value = amount
	end
end

local function warnBox(box, message)
	if box:GetAttribute("warning") then
		return
	end
	box:SetAttribute("warning", true)
	local oldText = box.PlaceholderText
	local oldColor = box.PlaceholderColor3
	box.Text = ""
	box.PlaceholderText = message
	box.PlaceholderColor3 = cfg.warningColor
	box.TextEditable = false
	task.delay(cfg.warningDuration, function()
		box.PlaceholderText = oldText
		box.PlaceholderColor3 = oldColor
		box.TextEditable = true
		box:SetAttribute("warning", false)
	end)
end

local function trimmed(text)
	return string.match(text, "^%s*(.-)%s*$")
end

local function clampBox(box)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local text = box.Text
		local length = utf8.len(text)
		if length and length > cfg.nameMaxLength then
			box.Text = string.sub(text, 1, utf8.offset(text, cfg.nameMaxLength + 1) - 1)
		end
	end)
end

local function invoke(request)
	if not mapAction then
		return nil, "offline"
	end
	local ok, result = pcall(mapAction.InvokeServer, mapAction, request)
	if not ok then
		warn(string.format("[maps] %s failed: %s", tostring(request.type), tostring(result)))
		return nil, "error"
	end
	return result
end

local function invokeAsync(request)
	task.spawn(invoke, request)
end

local function setLoadButtons(enabled)
	for handle in pairs(loadHandles) do
		handle.setEnabled(enabled)
	end
end

local function startLoadCooldown()
	if cooldownActive then
		return
	end
	cooldownActive = true
	setLoadButtons(false)
	task.delay(cfg.loadCooldown, function()
		cooldownActive = false
		setLoadButtons(true)
	end)
end

local function trackLoadHandle(handle)
	loadHandles[handle] = true
	if cooldownActive then
		handle.setEnabled(false)
	end
end

local function shownCounts(card)
	local likes = tonumber(card.data.likes) or 0
	local dislikes = tonumber(card.data.dislikes) or 0
	local confirmed = card.confirmed or votes.none
	local desired = card.desired or votes.none
	if confirmed ~= desired then
		if confirmed == votes.up then
			likes -= 1
		elseif confirmed == votes.down then
			dislikes -= 1
		end
		if desired == votes.up then
			likes += 1
		elseif desired == votes.down then
			dislikes += 1
		end
	end
	return math.max(likes, 0), math.max(dislikes, 0)
end

local function refreshVote(card)
	local likes, dislikes = shownCounts(card)
	writeCount(card.frame, "LCount", "+", likes)
	writeCount(card.frame, "DCount", "-", dislikes)
	local desired = card.desired or votes.none
	if card.likeHandle then
		card.likeHandle.setEnabled(true)
		card.likeButton:SetAttribute("active", desired == votes.up)
	end
	if card.dislikeHandle then
		card.dislikeHandle.setEnabled(true)
		card.dislikeButton:SetAttribute("active", desired == votes.down)
	end
end

local function pushVote(card)
	if card.voteBusy then
		return
	end
	card.voteBusy = true
	task.spawn(function()
		while (card.desired or votes.none) ~= (card.confirmed or votes.none) and cards.public[card.data.id] == card do
			local want = card.desired
			local result = invoke({ type = "vote", id = card.data.id, value = want })
			if type(result) == "table" and result.ok then
				card.data.likes = tonumber(result.likes) or 0
				card.data.dislikes = tonumber(result.dislikes) or 0
				local mine = tonumber(result.myVote) or votes.none
				card.confirmed = mine
				card.data.myVote = mine
				if card.desired == want then
					card.desired = mine
				end
				refreshVote(card)
			else
				card.desired = card.confirmed or votes.none
				refreshVote(card)
				break
			end
		end
		card.voteBusy = false
	end)
end

local function castVote(id, value)
	local card = cards.public[id]
	if not card then
		return
	end
	card.desired = (card.desired == value) and votes.none or value
	refreshVote(card)
	pushVote(card)
end

local function addParts(kind)
	if kind == "public" then
		return publicAdd, publicAddName
	end
	return localAdd, localAddName
end

local function toggleEdit(kind, id)
	local button, box = addParts(kind)
	if editing[kind] == id then
		editing[kind] = nil
		button.Image = defaultAddImage[button]
	else
		editing[kind] = id
		button.Image = cfg.editImage or defaultAddImage[button]
	end
	box.Text = ""
end

local function leaveEdit(kind)
	local button, box = addParts(kind)
	local id = editing[kind]
	editing[kind] = nil
	button.Image = defaultAddImage[button]
	box.Text = ""
	return id
end

function applySearch()
	local query = string.lower(trimmed(searchBox.Text))
	if query == "" then
		for _, card in pairs(cards.public) do
			card.frame.Visible = true
			card.frame.LayoutOrder = card.baseOrder
		end
		return
	end
	for _, card in pairs(cards.public) do
		local name = string.lower(card.data.name or "")
		local at = string.find(name, query, 1, true)
		if at then
			card.frame.Visible = true
			card.frame.LayoutOrder = (math.min(at, 99) * 100 + math.min(#name, 99)) * 10000 + card.baseOrder
		else
			card.frame.Visible = false
		end
	end
end

local function queueSearch()
	searchToken += 1
	local token = searchToken
	task.delay(cfg.searchDebounce, function()
		if token == searchToken then
			applySearch()
		end
	end)
end

local function orderKey(data)
	return tonumber(data.uploadedMs) or (tonumber(data.uploadedRaw) or 0) * 1000
end

local function resort(kind)
	resortPending[kind] = nil
	local list = {}
	for _, card in pairs(cards[kind]) do
		list[#list + 1] = card
	end
	table.sort(list, function(a, b)
		local left, right = orderKey(a.data), orderKey(b.data)
		if left ~= right then
			return left < right
		end
		return a.arrival < b.arrival
	end)
	for position, card in ipairs(list) do
		card.baseOrder = position
		card.frame.LayoutOrder = position
	end
	if kind == "public" then
		applySearch()
	end
end

local function queueResort(kind)
	if resortPending[kind] then
		return
	end
	resortPending[kind] = true
	task.defer(resort, kind)
end

local function applyTopVisibility()
	publicAdd.Visible = perms.managePublic
	publicAddName.Visible = perms.managePublic
	publicAddOwner.Visible = perms.managePublic
	searchBox.Visible = true
	infoLabel.Visible = not perms.saveLocal
	saveFrame.Visible = perms.saveLocal
end

local function applyCardPerms(card)
	if card.kind ~= "public" then
		return
	end
	if card.deleteButton then
		card.deleteButton.Visible = perms.managePublic
	end
	if card.editButton then
		card.editButton.Visible = perms.managePublic
	end
	if card.loadButton then
		card.loadButton.Visible = perms.loadPublic
	end
end

local function refreshAllPerms()
	for _, card in pairs(cards.public) do
		applyCardPerms(card)
	end
end

local kinds = table.freeze({
	public = {
		template = "MF",
		container = pmaps,
		votes = true,
		loadAction = "loadPublic",
		deleteAction = "delete",
		instantDelete = false,
		fields = function(data)
			return {
				NameL = data.name,
				Name = data.name,
				OwnerL = "by @" .. tostring(data.owner),
				Owner = tostring(data.owner),
				UploadedL = "Uploaded " .. tostring(data.uploaded),
				Uploaded = tostring(data.uploaded),
			}
		end,
	},
	private = {
		template = "MF2",
		container = savedMaps,
		votes = false,
		loadAction = "localLoad",
		deleteAction = "localDelete",
		instantDelete = true,
		fields = function(data)
			return {
				NameL = data.name,
				Name = data.name,
				UploadedL = "Uploaded " .. tostring(data.uploaded),
				Uploaded = tostring(data.uploaded),
			}
		end,
	},
})

local function playEntrance(frame, position)
	local scale = frame:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = frame
	end
	scale.Scale = cfg.cardStartScale
	local delayTime = math.clamp(position * cfg.cardStagger, 0, cfg.cardStaggerCap)
	local info = TweenInfo.new(cfg.cardTweenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delayTime)
	tweenService:Create(scale, info, { Scale = 1 }):Play()
end

local function destroyCard(card)
	if card.loadHandle then
		loadHandles[card.loadHandle] = nil
	end
	if editing[card.kind] == card.data.id then
		leaveEdit(card.kind)
	end
	if cards[card.kind][card.data.id] == card then
		cards[card.kind][card.data.id] = nil
	end
	card.frame:Destroy()
end

local function loadSucceeded(result)
	return result == "ok" or (type(result) == "table" and result.ok == true)
end

local function loadCooled(result)
	return result == "cooldown" or (type(result) == "table" and result.reason == "cooldown")
end

local function bindVoteButtons(card, spec)
	if not spec.votes then
		return
	end
	local row = grab(card.frame, "Buttons")
	local like = row and row:FindFirstChild("Like")
	local dislike = row and row:FindFirstChild("Dislike")
	if like then
		card.likeButton = like
		card.likeHandle = fxButton.bind(like, {
			hoverScale = cfg.voteHoverScale,
			clickScale = cfg.voteClickScale,
			duration = cfg.fxTime,
			onClick = function()
				castVote(card.data.id, votes.up)
			end,
		})
	end
	if dislike then
		card.dislikeButton = dislike
		card.dislikeHandle = fxButton.bind(dislike, {
			hoverScale = cfg.voteHoverScale,
			clickScale = cfg.voteClickScale,
			duration = cfg.fxTime,
			onClick = function()
				castVote(card.data.id, votes.down)
			end,
		})
	end
end

local function bindRowButtons(card, spec)
	local frame = card.frame
	card.deleteButton = grab(frame, "Delete")
	card.editButton = grab(frame, "Edit")
	card.loadButton = grab(frame, "Load")

	if card.deleteButton then
		fxButton.bind(card.deleteButton, {
			anim = false,
			onClick = function()
				local data = card.data
				if spec.instantDelete then
					destroyCard(card)
					task.spawn(function()
						local result = invoke({ type = spec.deleteAction, id = data.id })
						if not (type(result) == "table" and result.ok) then
							buildCard(card.kind, data)
						end
					end)
				else
					invokeAsync({ type = spec.deleteAction, id = data.id })
				end
			end,
		})
	end

	if card.editButton then
		fxButton.bind(card.editButton, {
			anim = false,
			onClick = function()
				toggleEdit(card.kind, card.data.id)
			end,
		})
	end

	if card.loadButton then
		local handle = fxButton.bind(card.loadButton, {
			hoverScale = cfg.loadHoverScale,
			clickScale = cfg.loadClickScale,
			duration = cfg.fxTime,
			onClick = function()
				if cooldownActive then
					return
				end
				startLoadCooldown()
				local id = card.data.id
				task.spawn(function()
					local result = invoke({ type = spec.loadAction, id = id })
					if not loadSucceeded(result) and not loadCooled(result) then
						warnBox(card.kind == "public" and searchBox or localAddName, cfg.loadWarning)
					end
				end)
			end,
		})
		card.loadHandle = handle
		trackLoadHandle(handle)
	end
end

function buildCard(kind, data)
	local spec = kinds[kind]
	local template = templates[kind]
	if not spec or not template or type(data) ~= "table" or type(data.id) ~= "string" then
		return
	end
	if kind == "public" and removedIds[data.id] then
		return
	end

	local card = cards[kind][data.id]
	if card then
		local previousOrder = orderKey(card.data)
		for key, value in pairs(data) do
			card.data[key] = value
		end
		writeFields(card.frame, spec.fields(card.data))
		if spec.votes then
			card.data.likes = tonumber(card.data.likes) or 0
			card.data.dislikes = tonumber(card.data.dislikes) or 0
			if data.myVote ~= nil and not card.voteBusy then
				local mine = tonumber(data.myVote) or votes.none
				card.confirmed = mine
				card.desired = mine
			end
			refreshVote(card)
		end
		if orderKey(card.data) ~= previousOrder then
			queueResort(kind)
		elseif spec.votes then
			applySearch()
		end
		return card
	end

	arrival += 1
	local frame = template:Clone()
	frame.Name = data.id
	frame.Visible = true
	frame.LayoutOrder = 2 ^ 30

	local mine = tonumber(data.myVote) or votes.none
	if spec.votes then
		data.likes = tonumber(data.likes) or 0
		data.dislikes = tonumber(data.dislikes) or 0
		data.myVote = mine
	end

	card = {
		kind = kind,
		frame = frame,
		data = data,
		arrival = arrival,
		baseOrder = 2 ^ 30,
		confirmed = mine,
		desired = mine,
		voteBusy = false,
	}
	cards[kind][data.id] = card

	writeFields(frame, spec.fields(data))
	bindVoteButtons(card, spec)
	bindRowButtons(card, spec)
	applyCardPerms(card)

	frame.Parent = spec.container
	playEntrance(frame, arrival % 12)

	if spec.votes then
		refreshVote(card)
	end
	queueResort(kind)

	return card
end

local function nameTooShort(box)
	if (utf8.len(trimmed(box.Text)) or 0) < cfg.nameMinLength then
		warnBox(box, cfg.nameWarning)
		return true
	end
	return false
end

local function onPublicAdd()
	if busy.public then
		return
	end

	if editing.public then
		if nameTooShort(publicAddName) then
			return
		end
		local newName = trimmed(publicAddName.Text)
		local id = leaveEdit("public")
		invokeAsync({ type = "rename", id = id, name = newName })
		return
	end

	if nameTooShort(publicAddName) then
		return
	end

	busy.public = true
	local result = invoke({
		type = "save",
		name = trimmed(publicAddName.Text),
		owner = trimmed(publicAddOwner.Text),
	})
	busy.public = false

	if result == "ok" then
		publicAddName.Text = ""
		publicAddOwner.Text = ""
	elseif result == "shortname" then
		warnBox(publicAddName, cfg.nameWarning)
	elseif result == "badowner" then
		warnBox(publicAddOwner, cfg.ownerWarning)
	elseif result ~= "cooldown" then
		warnBox(publicAddName, cfg.failWarning)
	end
end

local function onLocalAdd()
	if busy.private then
		return
	end

	if editing.private then
		if nameTooShort(localAddName) then
			return
		end
		local newName = trimmed(localAddName.Text)
		local id = leaveEdit("private")
		local card = cards.private[id]
		local oldName = card and card.data.name
		if card then
			card.data.name = newName
			writeFields(card.frame, kinds.private.fields(card.data))
		end
		task.spawn(function()
			local result = invoke({ type = "localRename", id = id, name = newName })
			local current = cards.private[id]
			if current and oldName and not (type(result) == "table" and result.ok) then
				current.data.name = oldName
				writeFields(current.frame, kinds.private.fields(current.data))
			end
		end)
		return
	end

	if nameTooShort(localAddName) then
		return
	end

	busy.private = true
	local result = invoke({ type = "localSave", name = trimmed(localAddName.Text) })
	busy.private = false

	if type(result) == "table" and result.ok then
		localAddName.Text = ""
		buildCard("private", result.map)
	elseif type(result) == "table" and result.reason == "shortname" then
		warnBox(localAddName, cfg.nameWarning)
	elseif not (type(result) == "table" and result.reason == "cooldown") then
		warnBox(localAddName, cfg.failWarning)
	end
end

for button, callback in pairs({ [publicAdd] = onPublicAdd, [localAdd] = onLocalAdd }) do
	fxButton.bind(button, {
		hoverScale = cfg.addHoverScale,
		clickScale = cfg.addClickScale,
		duration = cfg.fxTime,
		onClick = callback,
	})
end

for _, box in ipairs({ publicAddName, localAddName }) do
	clampBox(box)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(queueSearch)

local syncHandlers = {
	add = function(payload)
		buildCard("public", payload.map)
	end,

	remove = function(payload)
		local card = cards.public[payload.id]
		if card then
			destroyCard(card)
		end
	end,

	rename = function(payload)
		local card = cards.public[payload.id]
		if card and type(payload.name) == "string" then
			card.data.name = payload.name
			writeFields(card.frame, kinds.public.fields(card.data))
			applySearch()
		end
	end,

	vote = function(payload)
		if payload.voterId == player.UserId then
			return
		end
		local card = cards.public[payload.id]
		if card then
			card.data.likes = tonumber(payload.likes) or 0
			card.data.dislikes = tonumber(payload.dislikes) or 0
			refreshVote(card)
		end
	end,

	localRemove = function(payload)
		local card = cards.private[payload.id]
		if card then
			destroyCard(card)
		end
		warnBox(localAddName, cfg.failWarning)
	end,
}

local function flushSync()
	flushScheduled = false
	if #syncQueue == 0 then
		return
	end
	local batch = syncQueue
	syncQueue = {}
	for _, payload in ipairs(batch) do
		local handler = syncHandlers[payload.action]
		if handler then
			local ok, err = pcall(handler, payload)
			if not ok then
				warn("[maps] sync failed: " .. tostring(err))
			end
		end
	end
end

local function scheduleFlush()
	if ready and not flushScheduled then
		flushScheduled = true
		task.defer(flushSync)
	end
end

local function onSync(payload)
	if type(payload) ~= "table" or type(payload.action) ~= "string" then
		return
	end
	if payload.action == "remove" and type(payload.id) == "string" then
		removedIds[payload.id] = true
	end
	syncQueue[#syncQueue + 1] = payload
	scheduleFlush()
end

for _, container in ipairs({ pmaps, savedMaps }) do
	local layout = container:FindFirstChildWhichIsA("UIGridStyleLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
	end
end

applyTopVisibility()

task.spawn(function()
	local remotes = replicatedStorage:WaitForChild("Remotes", cfg.remoteTimeout)
	if remotes then
		mapsSync = remotes:WaitForChild("MapsSync", cfg.remoteTimeout)
		mapAction = remotes:WaitForChild("MapAction", cfg.remoteTimeout)
	end
	if not (mapsSync and mapAction) then
		warn("[maps] remotes missing")
		return
	end

	local folder = replicatedStorage:WaitForChild("Template", cfg.remoteTimeout)
	if folder then
		for kind, spec in pairs(kinds) do
			templates[kind] = folder:WaitForChild(spec.template, cfg.remoteTimeout)
		end
	end
	if not (templates.public and templates.private) then
		warn("[maps] card templates missing")
		return
	end

	mapsSync.OnClientEvent:Connect(onSync)

	local result
	for try = 1, cfg.fetchRetries do
		result = invoke({ type = "fetch" })
		if type(result) == "table" then
			break
		end
		task.wait(try * 2)
	end

	if type(result) == "table" then
		if type(result.perms) == "table" then
			perms.managePublic = result.perms.canManagePublic == true
			perms.saveLocal = result.perms.canSaveLocal == true
			perms.loadPublic = result.perms.canPublicLoad == true
			applyTopVisibility()
		end
		for _, map in ipairs(result.public or {}) do
			buildCard("public", map)
		end
		for _, map in ipairs(result.localMaps or {}) do
			buildCard("private", map)
		end
	end

	ready = true
	flushSync()
	refreshAllPerms()
end)