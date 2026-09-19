local players = game:GetService("Players")
local replicatedstorage = game:GetService("ReplicatedStorage")
local tweenservice = game:GetService("TweenService")

local player = players.LocalPlayer
local gui = script.Parent
local root = gui:WaitForChild("Root")
local window = root:WaitForChild("Window")
local mainframe = window:WaitForChild("MainFrame")
local maplist = mainframe:WaitForChild("MapList")
local closebutton = window:WaitForChild("CloseButton")
local searchbar = window:WaitForChild("SearchBar")
local searchbox = searchbar:WaitForChild("SearchBox")
local teleportrequest = replicatedstorage:WaitForChild("TeleportRequest")

local closeevent = gui:FindFirstChild("CloseFromTeleport")
if not closeevent then
	closeevent = Instance.new("BindableEvent")
	closeevent.Name = "CloseFromTeleport"
	closeevent.Parent = gui
end

local buttons = {}
local rows = {}
local linked = setmetatable({}, {__mode = "k"})
local states = setmetatable({}, {__mode = "k"})
local busy = false

local fadeinfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local moveinfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function clean(text)
	text = string.lower(tostring(text or ""))
	text = string.gsub(text, ":", "")
	text = string.gsub(text, "_", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return text
end

local function getsearchtext(button)
	local searchtext = button:GetAttribute("SearchText")
	if typeof(searchtext) == "string" and searchtext ~= "" then
		return clean(searchtext)
	end

	local mapname = button:GetAttribute("MapName")
	local description = button:GetAttribute("MapDescription")
	local partname = button:GetAttribute("TeleportPartName")

	if typeof(mapname) ~= "string" or mapname == "" then
		local title = button:FindFirstChild("MapTitle")
		mapname = title and title:IsA("TextLabel") and title.Text or button.Name
	end

	if typeof(description) ~= "string" then
		local label = button:FindFirstChild("MapDescription")
		description = label and label:IsA("TextLabel") and label.Text or ""
	end

	if typeof(partname) ~= "string" then
		partname = ""
	end

	searchtext = clean(mapname .. " " .. description .. " " .. button.Name .. " " .. partname)
	button:SetAttribute("SearchText", searchtext)
	return searchtext
end

local function getdestination(button)
	if button:GetAttribute("MapButtonReady") ~= true then
		return nil
	end

	local partname = button:GetAttribute("TeleportPartName")
	if typeof(partname) ~= "string" or partname == "" then
		return nil
	end

	return partname
end

local function getsound(button)
	local sound = button:FindFirstChild("TeleportClickSound")
	if sound and sound:IsA("Sound") then
		return sound
	end

	sound = Instance.new("Sound")
	sound.Name = "TeleportClickSound"
	sound.SoundId = "rbxassetid://542332175"
	sound.Volume = 0.45
	sound.Parent = button
	return sound
end

local function setresolved(button)
	local resolved = getdestination(button) ~= nil
	button.Active = true
	button.Selectable = resolved
	button.AutoButtonColor = false
	button:SetAttribute("Resolved", resolved)

	local outline = button:FindFirstChild("HoverOutline")
	if outline and outline:IsA("ImageLabel") then
		outline.ImageTransparency = 1
	end

	getsearchtext(button)
	return resolved
end

local function disablelegacy(button)
	for _, child in ipairs(button:GetChildren()) do
		if child:IsA("LocalScript") then
			local role = child:GetAttribute("Role")
			if role == "old_teleport" or child.Name == "OldTeleportScript" or child.Name == "Teleport Script" then
				child.Enabled = false
			end
		end
	end
end

local function teleport(button)
	if busy then
		return
	end

	local partname = getdestination(button)
	if not partname then
		return
	end

	busy = true
	getsound(button):Play()

	task.spawn(function()
		local ok, success = pcall(function()
			return teleportrequest:InvokeServer(partname)
		end)

		if ok and success == true then
			root.Visible = false
			closeevent:Fire()
		end

		task.delay(0.35, function()
			busy = false
		end)
	end)
end

local function hook(button)
	if linked[button] then
		setresolved(button)
		return
	end

	linked[button] = true
	disablelegacy(button)
	setresolved(button)

	local size = button.Size
	states[button] = {
		size = size,
		hoversize = UDim2.new(size.X.Scale * 1.04, size.X.Offset, size.Y.Scale * 1.04, size.Y.Offset),
	}

	button.MouseEnter:Connect(function()
		local state = states[button]
		local outline = button:FindFirstChild("HoverOutline")

		if state then
			tweenservice:Create(button, moveinfo, {Size = state.hoversize}):Play()
		end

		if outline and outline:IsA("ImageLabel") then
			tweenservice:Create(outline, fadeinfo, {ImageTransparency = 0}):Play()
		end
	end)

	button.MouseLeave:Connect(function()
		local state = states[button]
		local outline = button:FindFirstChild("HoverOutline")

		if state then
			tweenservice:Create(button, moveinfo, {Size = state.size}):Play()
		end

		if outline and outline:IsA("ImageLabel") then
			tweenservice:Create(outline, fadeinfo, {ImageTransparency = 1}):Play()
		end
	end)

	button.Activated:Connect(function()
		teleport(button)
	end)
end

local function ismapbutton(object)
	return object:IsA("TextButton") and object:FindFirstChild("MapTitle") ~= nil
end

local function collect()
	table.clear(buttons)
	table.clear(rows)

	for _, child in ipairs(maplist:GetChildren()) do
		if child:IsA("Frame") and child.Name == "MapRow" then
			table.insert(rows, child)
		end
	end

	for _, object in ipairs(maplist:GetDescendants()) do
		if ismapbutton(object) then
			table.insert(buttons, object)
			hook(object)
		end
	end
end

local function filter()
	local query = clean(searchbox.Text)

	for _, button in ipairs(buttons) do
		button.Visible = query == "" or string.find(getsearchtext(button), query, 1, true) ~= nil
	end

	for _, row in ipairs(rows) do
		local visible = false

		for _, object in ipairs(row:GetDescendants()) do
			if ismapbutton(object) and object.Visible then
				visible = true
				break
			end
		end

		row.Visible = visible
	end
end

local reloadqueued = false

local function reload()
	if reloadqueued then
		return
	end

	reloadqueued = true
	task.defer(function()
		reloadqueued = false
		collect()
		filter()
	end)
end

local function close()
	root.Visible = false
	closeevent:Fire()
end

searchbox:GetPropertyChangedSignal("Text"):Connect(filter)
closebutton.Activated:Connect(close)
maplist.DescendantAdded:Connect(reload)
maplist.DescendantRemoving:Connect(reload)

player.CharacterAdded:Connect(function()
	busy = false
end)

gui.Enabled = true
root.Visible = false
reload()