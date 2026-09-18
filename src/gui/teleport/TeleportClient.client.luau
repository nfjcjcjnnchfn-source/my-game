local players = game:GetService("Players")
local tweenservice = game:GetService("TweenService")
local soundservice = game:GetService("SoundService")
local runservice = game:GetService("RunService")

local player = players.LocalPlayer
local gui = script.Parent

local root = gui:WaitForChild("Root")
local window = root:WaitForChild("Window")
local mainframe = window:WaitForChild("MainFrame")
local maplist = mainframe:WaitForChild("MapList")
local closebutton = window:WaitForChild("CloseButton")
local searchbar = window:WaitForChild("SearchBar")
local searchbox = searchbar:WaitForChild("SearchBox")

local closeevent = gui:FindFirstChild("CloseFromTeleport")
if not closeevent then
	closeevent = Instance.new("BindableEvent")
	closeevent.Name = "CloseFromTeleport"
	closeevent.Parent = gui
end

local teleportfolder = workspace:WaitForChild("Teleport")

local busy = false
local buttons = {}
local rows = {}
local tokens = {}
local buttonstate = setmetatable({}, {__mode = "k"})

local fadeinfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local moveinfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function clean(text)
	text = tostring(text or "")
	text = string.lower(text)
	text = string.gsub(text, ":", "")
	text = string.gsub(text, "_", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return text
end

local function maketoken(text)
	text = tostring(text or "")
	text = string.gsub(text, "%s+", "")
	text = string.gsub(text, "'", "")
	text = string.gsub(text, "’", "")
	text = string.gsub(text, "[^%w_]", "")
	return text
end

local function gettext(button)
	local search = button:GetAttribute("SearchText")
	if typeof(search) == "string" and search ~= "" then
		return search
	end

	local name = button:GetAttribute("MapName")
	local desc = button:GetAttribute("MapDescription")

	if typeof(name) ~= "string" then
		name = button.Name
	end

	if typeof(desc) ~= "string" then
		desc = ""
	end

	search = clean(name .. " " .. desc .. " " .. button.Name)
	button:SetAttribute("SearchText", search)

	return search
end

local function getpart(button)
	if button:GetAttribute("MapButtonReady") ~= true then
		return nil
	end

	local partname = button:GetAttribute("TeleportPartName")
	if typeof(partname) ~= "string" or partname == "" then
		return nil
	end

	local part = teleportfolder:FindFirstChild(partname, true)
	if part and part:IsA("BasePart") then
		return part
	end

	return nil
end

local function rootpart()
	local character = player.Character or player.CharacterAdded:Wait()
	return character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 3)
end

local function humanoid()
	local character = player.Character or player.CharacterAdded:Wait()
	return character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 3)
end

local function offsetpart(part)
	local size = part.Size
	local up = math.max(size.Y * 0.5 + 4, 6)
	return part.CFrame + Vector3.new(0, up, 0)
end

local function teleport(button)
	if busy then
		return
	end

	local part = getpart(button)
	if not part then
		return
	end

	local rp = rootpart()
	if not rp then
		return
	end

	busy = true

	local hum = humanoid()
	local cf = offsetpart(part)

	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end

	rp.AssemblyLinearVelocity = Vector3.zero
	rp.AssemblyAngularVelocity = Vector3.zero
	rp.CFrame = cf

	if hum then
		task.defer(function()
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end

	task.delay(0.75, function()
		busy = false
	end)
end

local function buttonparts(button)
	local outline = button:FindFirstChild("HoverOutline")
	local title = button:FindFirstChild("MapTitle")
	local desc = button:FindFirstChild("MapDescription")
	local badge = button:FindFirstChild("MapBadge")
	local image = button:FindFirstChild("MapImage")

	return outline, title, desc, badge, image
end

local function click(button)
	local sound = button:FindFirstChild("TeleportClickSound")

	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "TeleportClickSound"
		sound.SoundId = "rbxassetid://542332175"
		sound.Volume = 0.45
		sound.Parent = button
	end

	sound:Play()
end

local function refresh(button)
	local ready = getpart(button) ~= nil
	local outline, title, desc, badge, image = buttonparts(button)

	button.Active = true
	button.Selectable = true
	button.AutoButtonColor = false
	button:SetAttribute("Resolved", ready)

	if title then
		title.Name = "MapTitle"
	end

	if desc then
		desc.Name = "MapDescription"
	end

	if badge then
		badge.Name = "MapBadge"
	end

	if outline then
		outline.ImageTransparency = 1
	end

	gettext(button)
end

local function hook(button)
	if tokens[button] then
		return
	end

	tokens[button] = true
	refresh(button)

	local size = button.Size
	buttonstate[button] = {
		size = size,
		hover = UDim2.new(size.X.Scale * 1.04, size.X.Offset, size.Y.Scale * 1.04, size.Y.Offset),
	}

	button.MouseEnter:Connect(function()
		local state = buttonstate[button]
		local outline = button:FindFirstChild("HoverOutline")

		if state then
			tweenservice:Create(button, moveinfo, {Size = state.hover}):Play()
		end

		if outline then
			tweenservice:Create(outline, fadeinfo, {ImageTransparency = 0}):Play()
		end
	end)

	button.MouseLeave:Connect(function()
		local state = buttonstate[button]
		local outline = button:FindFirstChild("HoverOutline")

		if state then
			tweenservice:Create(button, moveinfo, {Size = state.size}):Play()
		end

		if outline then
			tweenservice:Create(outline, fadeinfo, {ImageTransparency = 1}):Play()
		end
	end)

	button.MouseButton1Click:Connect(function()
		click(button)
		teleport(button)
	end)

	button.Activated:Connect(function()
		click(button)
		teleport(button)
	end)
end

local function collect()
	table.clear(buttons)
	table.clear(rows)

	for _, row in ipairs(maplist:GetChildren()) do
		if row:IsA("Frame") then
			if row.Name == "MapRow" then
				table.insert(rows, row)
			end

			for _, object in ipairs(row:GetDescendants()) do
				if object:IsA("TextButton") and object:FindFirstChild("MapTitle") then
					table.insert(buttons, object)
					hook(object)
				end
			end
		end
	end
end

local function filter()
	local query = clean(searchbox.Text)

	for _, button in ipairs(buttons) do
		local text = gettext(button)
		button.Visible = query == "" or string.find(text, query, 1, true) ~= nil
	end

	for _, row in ipairs(rows) do
		local visible = query == ""

		if not visible then
			for _, object in ipairs(row:GetDescendants()) do
				if object:IsA("TextButton") and object.Visible then
					visible = true
					break
				end
			end
		end

		row.Visible = visible
	end
end

local function close()
	root.Visible = false
	closeevent:Fire()
end

local function reload()
	collect()
	filter()
end

searchbox:GetPropertyChangedSignal("Text"):Connect(filter)

closebutton.MouseButton1Click:Connect(close)
closebutton.Activated:Connect(close)

maplist.ChildAdded:Connect(function()
	task.defer(reload)
end)

maplist.ChildRemoved:Connect(function()
	task.defer(reload)
end)

teleportfolder.ChildAdded:Connect(function()
	task.defer(reload)
end)

teleportfolder.ChildRemoved:Connect(function()
	task.defer(reload)
end)

gui.Enabled = true
root.Visible = false

reload()