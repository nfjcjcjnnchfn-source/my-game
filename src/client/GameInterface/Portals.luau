return function(rootGui)
	local shared = game:GetService("ReplicatedStorage")
	local player = game:GetService("Players").LocalPlayer
	local gui = player:WaitForChild("PlayerGui")
	local config = require(shared:WaitForChild("PortalConfig"))
	local distance = require(shared:WaitForChild("PortalRange"))
	local network = shared:WaitForChild("PortalRemotes")
	local request = network:WaitForChild("RequestTeleport")
	local worldRequest = network:WaitForChild("RequestWorldTeleport")
	local run = game:GetService("RunService")
	local loading = require(script.Parent:WaitForChild("Loading"))
	local sound = Instance.new("Sound")
	sound.SoundId = config.SoundId
	sound.Parent = game:GetService("SoundService")
	local nextClick = 0
	local sameTarget
	local function send(remote, id, skip)
		if os.clock() < nextClick or loading.busy() then return end
		nextClick = os.clock() + 0.6
		sameTarget = skip
		remote:FireServer(id)
	end
	network:WaitForChild("Arrived").OnClientEvent:Connect(function(target)
		sound:Play()
		if sameTarget ~= target then loading.show(config.LoadingSeconds) end
		sameTarget = nil
	end)

	local balance = require(shared:WaitForChild("AscensionBalance"))
	local rgb = Color3.fromRGB
	local palette = {
		Cash = {rgb(145,255,89),rgb(27,232,92)},
		Prestige = {rgb(96,229,255),rgb(54,130,255)},
		MegaPrestige = {rgb(255,131,90),rgb(249,49,78)},
		SuperPrestige = {rgb(255,248,81),rgb(255,174,11)},
		UltraPrestige = {rgb(255,106,223),rgb(170,62,255)}
	}
	local function surface(name)
		local screen = Instance.new("ScreenGui")
		screen.Name = name
		screen.ResetOnSpawn = false
		screen.IgnoreGuiInset = true
		screen.Enabled = false
		screen.DisplayOrder = -2
		screen.Parent = gui
		return screen
	end
	local function display(anchor,sourceTitle)
		local title = surface("WorldName")
		local goals = surface("WorldGoals")
		local original = sourceTitle:FindFirstChildWhichIsA("TextLabel",true)
		local template = shared:FindFirstChild("Stats")
		local function text(parent,key,caption,top,bottom)
			local label = Instance.new("TextLabel")
			local sample = template and template:FindFirstChild(key,true)
			if not sample or not sample:IsA("TextLabel") then sample = original end
			if sample then label.FontFace = sample.FontFace else label.Font = Enum.Font.GothamBold end
			label.Name = key
			label.AnchorPoint = Vector2.new(0.5,0.5)
			label.BackgroundTransparency = 1
			label.AutoLocalize = false
			label.TextScaled = false
			label.TextWrapped = false
			label.TextColor3 = rgb(255,251,246)
			label.Text = caption
			local ink = Instance.new("UIStroke")
			ink.Color = rgb(12,9,23)
			ink.LineJoinMode = Enum.LineJoinMode.Round
			ink.Parent = label
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Color = ColorSequence.new(top,bottom)
			gradient.Parent = label
			label.Parent = parent
			return {label=label,ink=ink,caption=caption}
		end
		local heading = text(title,"World",original and original.Text or "World 2",rgb(255,248,85),rgb(255,161,10))
		local subtitle = text(goals,"Requirements","Requirements",rgb(255,227,103),rgb(255,162,28))
		local rows = {}
		for i,goal in ipairs(balance.world) do
			local pair = palette[goal[1]] or palette.SuperPrestige
			local caption = goal[1]:gsub("(%l)(%u)","%1 %2").."  "..goal[2]
			rows[i] = text(goals,goal[1],caption,pair[1],pair[2])
			rows[i].goal = goal
		end
		local function place(row,x,y,width,size)
			local label = row.label
			if row.size ~= size or row.width ~= width then
				row.size,row.width = size,width
				label.Size = UDim2.fromOffset(width,math.ceil(size*1.35))
				label.TextSize = size
				row.ink.Thickness = math.clamp(size*0.095,1.7,4.6)
			end
			local position = UDim2.fromOffset(math.floor(x+0.5),math.floor(y+0.5))
			if label.Position ~= position then label.Position = position end
		end
		local nextCheck = 0
		local function update(rise,hint,button)
			local camera = workspace.CurrentCamera
			if not camera or not anchor.Parent then return false end
			local point = anchor:IsA("Attachment") and anchor.WorldPosition or anchor.Position
			local screen,onScreen = camera:WorldToViewportPoint(point)
			if screen.Z <= 0 then return false end
			if not onScreen and (screen.X < 0 or screen.X > camera.ViewportSize.X or screen.Y < -60 or screen.Y > camera.ViewportSize.Y+60) then return false end
			local view = camera.ViewportSize
			local width = math.floor(math.min(680,view.X*0.95))
			local factor = 1-0.27*math.clamp((screen.Z-12)/46,0,1)
			local size = math.max(12,math.floor(math.min(40,width/13.8,view.Y/11.5)*factor+0.5))
			local line = math.ceil(size*1.23)
			local big = math.ceil(size*1.55)
			local extent = line*(#rows+1)*0.5
			local x = math.clamp(screen.X,width*0.5,math.max(width*0.5,view.X-width*0.5))
			local top = 12+big*0.65
			local lift = rise*(extent+big*0.7+6)
			local y = math.clamp(screen.Y,top+lift,math.max(top+lift,view.Y-extent*rise-10))
			place(heading,x,y-lift,width,big)
			local widthButton = math.floor(math.min(190,size*4.8))
			if button.Size.X.Offset ~= widthButton then button.Size = UDim2.fromOffset(widthButton,math.floor(widthButton*0.8)) end
			if hint > 0 then
				local start = y-extent+line*0.5
				place(subtitle,x,start,width,size)
				local now = os.clock()
				local check = now >= nextCheck
				local data = check and player:FindFirstChild("PlayerData")
				if check then nextCheck = now+0.12 end
				for i,row in ipairs(rows) do
					place(row,x,start+i*line,width,size)
					if check then
						local ready = balance.check(data,row.goal)
						if ready ~= row.ready then
							row.ready = ready
							row.label.Text = row.caption..(ready and "  ✓" or "")
						end
					end
				end
			end
			return true
		end
		return title,goals,update
	end
	local function open(id)
		return not id or player:GetAttribute("Portal_" .. id) == true
	end
	local function rootPart()
		return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	end

	task.spawn(function()
		local main = gui:WaitForChild(config.UI.screenName)
		local frame = main:WaitForChild(config.UI.frameName)
		for _, world in ipairs(config.Worlds) do
			local button = frame:FindFirstChild(world.buttonName, true)
			if button and button:IsA("GuiButton") then
				local lock = world.lockName and frame:FindFirstChild(world.lockName, true)
				local label = button:FindFirstChildWhichIsA("TextLabel", true)
				local function refresh()
					local allowed = open(world.unlock)
					button.Interactable = allowed
					if world.unlock then
						button.BackgroundColor3 = allowed and config.UI.unlockedColor or config.UI.lockedColor
						if lock then
							lock.Visible = not allowed
							if lock:IsA("ImageLabel") then lock.ImageTransparency = 0 end
						end
						if label then label.Visible = allowed end
					end
				end
				if world.unlock then player:GetAttributeChangedSignal("Portal_" .. world.unlock):Connect(refresh) end
				frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
				refresh()
				button.Activated:Connect(function()
					if not open(world.unlock) then return end
					local zone = world.fPart and workspace:FindFirstChild(world.fPart, true)
					local root = rootPart()
					local skip
					if root and zone and zone:IsA("BasePart") then
						local p = zone.CFrame:PointToObjectSpace(root.Position)
						local h = zone.Size * 0.5
						if math.abs(p.X)<=h.X and math.abs(p.Y)<=h.Y and math.abs(p.Z)<=h.Z then skip = world.targetName end
					end
					send(worldRequest, world.id, skip)
				end)
			end
		end
	end)

	local content = game:GetService("ContentProvider")
	local controllers, names, queued = {}, {}, {}
	local function smooth(t)
		return t*t*(3-2*t)
	end

	local function layer(panel, button)
		local keys = {}
		for _, node in ipairs(panel:GetDescendants()) do
			local function add(key, force)
				local base = node[key]
				local target = force and 0 or base
				if target < 1 then
					table.insert(keys, {node = node, key = key, base = base, target = target})
				end
			end
			if node:IsA("GuiObject") then add("BackgroundTransparency") end
			if node:IsA("ImageLabel") or node:IsA("ImageButton") then add("ImageTransparency", node == button) end
			if node:IsA("TextLabel") or node:IsA("TextButton") then
				add("TextTransparency", not button or node == button)
				add("TextStrokeTransparency")
			end
			if node:IsA("UIStroke") then add("Transparency", not button) end
		end
		local last = -1
		return function(alpha)
			if alpha == last then return end
			last = alpha
			if alpha == 0 then panel.Enabled = false end
			for _, key in ipairs(keys) do
				key.node[key.key] = alpha < 0 and key.base or 1 - (1-key.target)*alpha
			end
			if alpha > 0 then panel.Enabled = true end
		end
	end

	local function detach(part)
		local state = controllers[part]
		if not state then return end
		controllers[part] = nil
		for _, link in ipairs(state.links) do link:Disconnect() end
		state.clone:Destroy()
		if state.title then state.title:Destroy() state.preview:Destroy() end
		for panel, saved in pairs(state.originals) do
			if panel.Parent then
				if saved.paint then saved.paint(-1) end
				panel.StudsOffset = saved.offset
				panel.MaxDistance = saved.limit
				panel.Adornee = saved.anchor
				panel.Enabled = saved.enabled
			end
		end
	end

	local attach
	local function schedule(part)
		if queued[part] then return end
		queued[part] = true
		task.defer(function()
			queued[part] = nil
			local portal = names[part.Name]
			if portal and part:IsDescendantOf(workspace) then attach(part, portal) end
		end)
	end

	attach = function(part, portal)
		if controllers[part] then return end
		local defaults = config.Defaults
		local function find(name)
			local obj = part:FindFirstChild(name, true)
			if obj and obj:IsA("BillboardGui") then return obj end
		end
		local title = find(portal.mainName or defaults.mainName)
		local source = find(portal.tpName or defaults.tpName)
		local preview = find(portal.previewName or defaults.previewName)
		if not title or not source then return end
		local _, anchor = distance(part, portal, Vector3.zero)
		if not anchor then return end
		if not source:FindFirstChildWhichIsA("GuiButton",true) then return end
		local clone = source:Clone()
		if not clone then return end
		local button = clone:FindFirstChildWhichIsA("ImageButton", true) or clone:FindFirstChildWhichIsA("GuiButton", true)
		if not button then clone:Destroy() return end
		local state = {links = {}, originals = {}, clone = clone}
		controllers[part] = state
		local function prepare(item,hidden)
			local saved = {enabled = item.Enabled, offset = item.StudsOffset, limit = item.MaxDistance, anchor = item.Adornee}
			state.originals[item] = saved
			item.Enabled = false
			local parent = item.Parent
			item.Adornee = saved.anchor or ((parent:IsA("Attachment") or parent:IsA("BasePart")) and parent or anchor)
			item.MaxDistance = 165
			if item ~= source and not hidden then
				saved.paint = layer(item)
				saved.paint(0)
				return saved.paint
			end
		end
		local updateBoard,paintTitle,paintPreview
		if portal.id == balance.worldPortal then
			prepare(title,true)
			if preview then prepare(preview,true) end
			state.title,state.preview,updateBoard = display(anchor,title)
			paintTitle = layer(state.title)
			paintPreview = layer(state.preview)
			paintTitle(0)
			paintPreview(0)
		else
			paintTitle = prepare(title)
			paintPreview = preview and prepare(preview)
		end
		prepare(source)
		clone.Name = "Travel_" .. portal.id
		clone.Adornee = source.Adornee
		clone.MaxDistance = 165
		clone.ResetOnSpawn = false
		clone.AlwaysOnTop = true
		clone.Active = true
		clone.Enabled = false
		button.Visible = true
		button.Active = true
		button.Interactable = false
		for _, node in ipairs(clone:GetDescendants()) do
			if node:IsA("TextLabel") or node:IsA("TextButton") then
				local text = node.Text:gsub("<.->",""):gsub("%s+",""):lower()
				if text == "teleport" then
					node.Text = ""
					if node:IsA("TextLabel") and not button:IsDescendantOf(node) then node.Visible = false end
				end
			end
		end
		local parent = button.Parent
		while parent and parent ~= clone do
			if parent:IsA("GuiObject") then parent.Visible = true end
			parent = parent.Parent
		end
		local paintButton = layer(clone, button)
		paintButton(0)
		clone.Parent = gui
		task.spawn(function()
			pcall(content.PreloadAsync, content, {clone})
		end)
		local function usable()
			return not portal.hasRequirements or open(portal.id)
		end
		local base = title.StudsOffset
		local near, rise, opacity, hint, heading = false, 0, 0, 0, 0
		local function activate()
			local root = rootPart()
			if root and near and button.Interactable and usable() and distance(part, portal, root.Position) <= 33 then
				send(request, portal.id)
			end
		end
		table.insert(state.links, button.Activated:Connect(activate))
		state.update = function(root, dt)
			local range = root and distance(part, portal, root.Position) or math.huge
			near = range <= (near and 33 or 30)
			local readable = updateBoard and range <= 45 or near
			if range >= 88 and heading == 0 and rise == 0 and opacity == 0 and hint == 0 then return end
			local target = math.clamp((88-range)/15,0,1)
			heading = heading + (target-heading)*(1-math.exp(-16*dt))
			if math.abs(target-heading) < 0.001 then heading = target end
			
			local nextRise = math.clamp(rise + (readable and 2.8 or -3.2)*dt,0,1)
			if nextRise ~= rise then
				rise = nextRise
				if not updateBoard then title.StudsOffset = base + Vector3.new(0,5*smooth(rise),0) end
			end
			local allowed = usable()
			local show = near and rise > 0.38 and allowed
			local showHint = readable and rise > 0.38 and not allowed
			hint = math.clamp(hint + (showHint and 5 or -7)*dt,0,1)
			local visible = not updateBoard or updateBoard(smooth(rise),hint,clone)
			paintTitle(visible and smooth(heading) or 0)
			if paintPreview then paintPreview(visible and smooth(hint) or 0) end
			opacity = math.clamp(opacity + (show and hint < 0.25 and 5 or -7)*dt,0,1)
			paintButton(smooth(opacity))
			local enabled = visible and show and opacity >= 0.65
			if button.Interactable ~= enabled then button.Interactable = enabled end
		end
		local function rebuild()
			if controllers[part] ~= state then return end
			detach(part)
			schedule(part)
		end
		for panel in pairs(state.originals) do
			table.insert(state.links, panel.DescendantAdded:Connect(rebuild))
			table.insert(state.links, panel.DescendantRemoving:Connect(rebuild))
		end
		table.insert(state.links,part.DescendantAdded:Connect(function(node)
			if node:IsA("BillboardGui") and node.Name == (portal.previewName or defaults.previewName) and not state.originals[node] then rebuild() end
		end))
		table.insert(state.links, part.DescendantRemoving:Connect(function(node)
			if state.originals[node] or node == anchor then rebuild() end
		end))
	end

	for _, portal in ipairs(config.Portals) do
		names[portal.guiPartName] = portal
		local part = workspace:FindFirstChild(portal.guiPartName, true)
		if part then schedule(part) end
	end
	workspace.DescendantAdded:Connect(function(node)
		if not names[node.Name] and not node:IsA("GuiBase2d") and not node:IsA("GuiButton") and not node:IsA("Attachment") and not node:IsA("BasePart") then return end
		local part = node
		while part and part ~= workspace do
			if names[part.Name] then
				if not controllers[part] then schedule(part) end
				break
			end
			part = part.Parent
		end
	end)
	workspace.DescendantRemoving:Connect(function(node)
		if controllers[node] then detach(node) end
	end)
	run.PreRender:Connect(function(dt)
		local root = rootPart()
		for _, state in pairs(controllers) do state.update(root, math.min(dt,0.1)) end
	end)
end