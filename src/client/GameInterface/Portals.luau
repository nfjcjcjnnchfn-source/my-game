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
		Cash = {rgb(127,255,140),rgb(33,239,125)},
		Prestige = {rgb(110,225,255),rgb(78,154,255)},
		MegaPrestige = {rgb(255,135,119),rgb(255,73,109)},
		SuperPrestige = {rgb(255,242,99),rgb(255,170,39)},
		UltraPrestige = {rgb(255,123,246),rgb(182,92,255)}
	}
	local function surface(name,anchor)
		local board = Instance.new("BillboardGui")
		board.Name = name
		board.Enabled = false
		board.Adornee = anchor
		board.LightInfluence = 0
		board.AlwaysOnTop = true
		board.MaxDistance = 165
		board.Parent = gui
		return board
	end
	local function text(parent,name,caption,x,y,w,h,top,bottom,alignment,width)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(x,y)
		label.Size = UDim2.fromScale(w,h)
		label.Text = caption
		label.TextScaled = true
		label.TextWrapped = false
		label.TextXAlignment = alignment
		label.TextColor3 = rgb(255,250,242)
		label.Font = Enum.Font.GothamBlack
		label.TextStrokeTransparency = 1
		local ink = Instance.new("UIStroke")
		ink.Color = rgb(14,11,35)
		ink.Thickness = width
		ink.Parent = label
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(top,bottom)
		gradient.Parent = label
		label.Parent = parent
		return label
	end
	local function display(anchor,sourceTitle)
		local title = surface("WorldName",anchor)
		local preview = surface("WorldGoals",anchor)
		local original = sourceTitle:FindFirstChildWhichIsA("TextLabel",true)
		local align = Enum.TextXAlignment
		text(title,"NameLabel",original and original.Text or "World 2",0,0,1,1,rgb(255,241,99),rgb(255,149,18),align.Center,2.7)
		local card = Instance.new("Frame")
		card.Name = "Requirements"
		card.Size = UDim2.fromScale(1,1)
		card.BackgroundColor3 = rgb(21,19,49)
		card.BackgroundTransparency = 0.12
		card.BorderSizePixel = 0
		card.Parent = preview
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.09,0)
		corner.Parent = card
		local border = Instance.new("UIStroke")
		border.Color = rgb(255,186,52)
		border.Thickness = 1.6
		border.Parent = card
		text(card,"Heading","Requirements",0.05,0.036,0.9,0.165,rgb(255,233,128),rgb(255,162,50),align.Center,1.8)
		local rows = {}
		local step = 0.746/#balance.world
		for i,goal in ipairs(balance.world) do
			local colors = palette[goal[1]]
			local y = 0.222+(i-1)*step
			local h = step*0.82
			local caption = goal[1]:gsub("(%l)(%u)","%1 %2")
			local mark = text(card,"Status","•",0.024,y,0.073,h,colors[1],colors[2],align.Center,1.1)
			local label = text(card,goal[1],caption,0.11,y,0.565,h,colors[1],colors[2],align.Left,1.45)
			local cost = text(card,"Amount",goal[2],0.685,y,0.267,h,colors[1],colors[2],align.Right,1.45)
			rows[i] = {goal=goal,mark=mark,label=label,cost=cost}
		end
		local nextCheck,lastWidth,lastLift = 0,0,-1
		local function update(rise,hint,button)
			local camera = workspace.CurrentCamera
			if not camera then return end
			local viewport = camera.ViewportSize
			local point = anchor:IsA("Attachment") and anchor.WorldPosition or anchor.Position
			local distanceToCamera = (camera.CFrame.Position-point).Magnitude
			local limit = math.min(viewport.X*0.87,viewport.Y*1.04,376)
			local w = math.floor(limit*(1-0.21*math.clamp((distanceToCamera-9)/33,0,1))+0.5)
			if w < 1 then return end
			local height = math.floor(w*0.522)
			local titleHeight = math.max(1,math.floor(w*0.136))
			if w ~= lastWidth then
				preview.Size = UDim2.fromOffset(w,height)
				title.Size = UDim2.fromOffset(math.floor(w*0.78),titleHeight)
				button.Size = UDim2.fromOffset(math.floor(w*0.62),math.floor(w*0.50))
				lastWidth = w
			end
			local lift = math.floor(rise*(height*0.5+titleHeight*0.5+9)+0.5)
			local offset = lift/titleHeight
			if offset ~= lastLift then
				title.SizeOffset = Vector2.new(0,offset)
				lastLift = offset
			end
			if hint <= 0 or os.clock() < nextCheck then return end
			nextCheck = os.clock()+0.12
			local data = player:FindFirstChild("PlayerData")
			for _,row in ipairs(rows) do
				local ready = balance.check(data,row.goal)
				if ready ~= row.ready then
					row.ready = ready
					row.mark.Text = ready and "✓" or "•"
					local tint = ready and rgb(255,255,248) or rgb(240,235,244)
					row.label.TextColor3 = tint
					row.cost.TextColor3 = tint
				end
			end
		end
		return title,preview,update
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
		if not title or not source or portal.hasRequirements and not preview then return end
		local _, anchor = distance(part, portal, Vector3.zero)
		if not anchor or not source:FindFirstChildWhichIsA("GuiButton", true) then return end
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
		if preview and portal.id == balance.worldPortal then
			prepare(title,true)
			prepare(preview,true)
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
			if range >= 88 and heading == 0 and rise == 0 and opacity == 0 and hint == 0 then return end
			local target = math.clamp((88-range)/15,0,1)
			heading = heading + (target-heading)*(1-math.exp(-16*dt))
			if math.abs(target-heading) < 0.001 then heading = target end
			paintTitle(smooth(heading))
			local nextRise = math.clamp(rise + (near and 2.8 or -3.2)*dt,0,1)
			if nextRise ~= rise then
				rise = nextRise
				if not updateBoard then title.StudsOffset = base + Vector3.new(0,5*smooth(rise),0) end
			end
			local allowed = usable()
			local show = near and rise > 0.38 and allowed
			local showHint = near and rise > 0.38 and not allowed
			hint = math.clamp(hint + (showHint and 5 or -7)*dt,0,1)
			if updateBoard then updateBoard(smooth(rise),hint,clone) end
			if paintPreview then paintPreview(smooth(hint)) end
			opacity = math.clamp(opacity + (show and hint < 0.25 and 5 or -7)*dt,0,1)
			paintButton(smooth(opacity))
			local enabled = show and opacity >= 0.65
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
		if not names[node.Name] and not node:IsA("GuiBase2d") and not node:IsA("Attachment") and not node:IsA("BasePart") then return end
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