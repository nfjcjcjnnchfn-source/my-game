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
	sound.SoundId = "rbxassetid://4562690876"
    sound.Volume=.45
    local pointerSound=Instance.new("Sound")
    pointerSound.SoundId="rbxassetid://139800881181209"
    pointerSound.Volume=.22
    pointerSound.Parent=script
    local lastPoint=-1
    local motionTween=game:GetService("TweenService")
    local function hoverButton(target,visual,ray)
        local scale=Instance.new("UIScale")
        scale.Parent=visual
        local hovering,down=false,false
        local function update()
            motionTween:Create(scale,TweenInfo.new(down and .055 or .105,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=down and .92 or hovering and 1.105 or 1}):Play()
            if ray then motionTween:Create(ray,TweenInfo.new(.095),{Rotation=hovering and 7 or 0}):Play() end
        end
        local function enter()
            if not target.Interactable then return end
            hovering=true
            update()
            if time()-lastPoint>.09 and not player:GetAttribute("ReefMuted") then
                lastPoint=time()
                pointerSound:Play()
            end
        end
        local function leave() hovering=false down=false update() end
        target.MouseEnter:Connect(enter)
        target.SelectionGained:Connect(enter)
        target.MouseLeave:Connect(leave)
        target.SelectionLost:Connect(leave)
        target.MouseButton1Down:Connect(function() down=true update() end)
        target.MouseButton1Up:Connect(function() down=false update() end)
        target:GetPropertyChangedSignal("Interactable"):Connect(function() if not target.Interactable then leave() end end)
    end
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
		if not player:GetAttribute("ReefMuted") then sound:Play() end
		if sameTarget ~= target then loading.show(config.LoadingSeconds) end
		sameTarget = nil
	end)

	local balance = require(shared:WaitForChild("AscensionBalance"))
	local rgb = Color3.fromRGB
	local palette = {
		Cash = {rgb(143,255,86),rgb(0,235,85)},
		Prestige = {rgb(80,248,255),rgb(20,113,255)},
		MegaPrestige = {rgb(255,110,99),rgb(255,20,69)},
		SuperPrestige = {rgb(255,255,60),rgb(255,156,0)},
		UltraPrestige = {rgb(255,106,223),rgb(170,62,255)}
	}
	local motion = require(script.Parent:WaitForChild("BillboardMotion"))
	local board = {}
	local function surface(name,anchor)
		local panel = Instance.new("BillboardGui")
		panel.Name = name
		panel.Adornee = anchor
		panel.AlwaysOnTop = true
		panel.LightInfluence = 0
		panel.MaxDistance = 165
		panel.ResetOnSpawn = false
		panel.Active = false
		panel.Enabled = false
		panel.Parent = gui
		return panel
	end
	local function ease(x)
		return x*x*x*(10+x*(6*x-15))
	end
	local function advance(x,active,dt,opening,closing)
		return math.clamp(x+(active and dt/opening or -dt/closing),0,1)
	end
	local function animate()
		local shown,near=false,false
		local light,lift,details,action=0,0,0,0
		return function(range,allowed,dt)
			shown=range<=(shown and 64 or 58)
			near=range<=(near and 33 or 30)
			local raised=lift==1
			details=advance(details,near and raised and not allowed and action==0,dt,0.36,0.26)
			action=advance(action,near and raised and allowed and details==0,dt,0.24,0.19)
			local clear=details==0 and action==0
			if clear then
				lift=advance(lift,near and light==1,dt,0.42,0.34)
			end
			light=advance(light,shown or lift>0,dt,0.29,0.32)
			return ease(light),ease(lift),details,ease(action),near
		end
	end
	local function display(anchor,sourceTitle,portal)
		local title = surface("WorldName_"..portal.id,anchor)
		local goals = surface("WorldGoals_"..portal.id,anchor)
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
		local heading = text(title,"World",original and original.Text or (portal.hasRequirements and "World 2" or "Back"),rgb(255,248,85),rgb(255,161,10))
		local subtitle = portal.hasRequirements and text(goals,"Requirements","Requirements",rgb(255,227,103),rgb(255,162,28))
		local rows = {}
		for i,goal in ipairs(portal.hasRequirements and balance.world or {}) do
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
				row.ink.Thickness = math.clamp(size*0.08075,1.45,3.91)
			end
			local position = UDim2.fromOffset(math.floor(x+0.5),math.floor(y+0.5))
			if label.Position ~= position then label.Position = position end
		end
		local nextCheck = 0
		local previousSize
		local previousLift,previousHint
		local function reveal(row,alpha,y,width)
			local transparency=1-alpha
			row.label.TextTransparency=transparency
			row.ink.Transparency=transparency
			row.label.Position=UDim2.fromOffset(width*0.5,y+(1-alpha)*7)
		end
		local function paintRows(value,width,line)
			if previousHint==value then return end
			previousHint=value
			local delay=0.32/math.max(1,#rows)
			local function opacity(i)
				return ease(math.clamp((value-i*delay)/0.68,0,1))
			end
			reveal(subtitle,opacity(0),line*2.5,width)
			for i,row in ipairs(rows) do
				reveal(row,opacity(i),line*(2.5+i),width)
			end
			goals.Enabled=value>0
		end
		local function update(lift,hint,button)
			local camera = workspace.CurrentCamera
			if not camera or not anchor.Parent then return false end
			local point = anchor:IsA("Attachment") and anchor.WorldPosition or anchor.Position
			local screen = camera:WorldToViewportPoint(point)
			local view = camera.ViewportSize
			if screen.Z <= 0 or view.X<1 or view.Y<1 then return false end
			local cap = math.min(34,view.X/17,view.Y/12)
			local size = math.max(10,math.floor(cap+0.5))
			local width = size*16
			local line = math.ceil(size*1.36)
			local height = line*(#balance.world+3)
			local half = height*0.5
			if screen.X < -width/2 or screen.X > view.X+width/2 or screen.Y < -half or screen.Y > view.Y+half then return false end
			if previousSize ~= size then
				previousSize = size
				previousLift,previousHint=nil,nil
				local canvas = UDim2.fromOffset(width,height)
				title.Size,goals.Size = canvas,canvas
				place(heading,width/2,line*0.9,width,math.ceil(size*1.5))
				if subtitle then place(subtitle,width/2,line*2.5,width,math.ceil(size*1.1)) end
				for i,row in ipairs(rows) do
					place(row,width/2,line*(2.5+i),width,size)
				end
				button.Size=UDim2.fromOffset(size*5.5,size*5.5)
			end
			if previousLift~=lift then
				previousLift=lift
				heading.label.Position=UDim2.fromOffset(width*0.5,half+(line*0.9-half)*lift)
			end
			if subtitle then
				paintRows(hint,width,line)
				if goals.Enabled~=(hint>0) then goals.Enabled=hint>0 end
			end
			if subtitle and hint>0.01 then
				board.x,board.half=screen.X,width*0.46
				board.top,board.bottom=screen.Y-half+line*1.85,screen.Y+half
				motion.goals44=board
				local now=os.clock()
				if now>=nextCheck then
					nextCheck=now+0.1
					local data=player:FindFirstChild("PlayerData")
					for _,row in ipairs(rows) do
						local ready=balance.check(data,row.goal)
						if ready~=row.ready then
							row.ready=ready
							row.label.Text=row.caption..(ready and "  ✓" or "")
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
                hoverButton(button,button)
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
	local function layer(panel, button)
		local keys = {}
		for _, node in ipairs(panel:GetDescendants()) do
			local function add(key, force)
				local base = node[key]
				local target = force and 0 or base
				if target < 1 then
					table.insert(keys, {node = node, key = key, target = target})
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
			for _, key in ipairs(keys) do
				key.node[key.key] = 1-(1-key.target)*alpha
			end
			panel.Enabled=alpha>0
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
		local function prepare(item)
			state.originals[item]={enabled=item.Enabled,offset=item.StudsOffset,limit=item.MaxDistance,anchor=item.Adornee}
			item.Enabled=false
		end
		local emitter=part:FindFirstChildWhichIsA("ParticleEmitter",true)
		local focus=emitter and emitter.Parent
		if not focus or not (focus:IsA("BasePart") or focus:IsA("Attachment")) then focus=anchor end
		prepare(title)
		if preview then prepare(preview) end
		local updateBoard
		state.title,state.preview,updateBoard=display(focus,title,portal)
		local paintTitle=layer(state.title)
		paintTitle(0)
		prepare(source)
		clone.Name = "Travel_" .. portal.id
		clone.Adornee = focus
		clone.MaxDistance = 165
		clone.ResetOnSpawn = false
		clone.AlwaysOnTop = true
		clone.Active = true
		clone.Enabled = false
        -- Rebuild only the local billboard. Original world objects remain intact.
        clone:ClearAllChildren()
        button=Instance.new("ImageButton")
        button.Name="PortalPointer"
        button.Size=UDim2.fromScale(.88,.88)
        button.AnchorPoint=Vector2.new(.5,.5)
        button.Position=UDim2.fromScale(.5,.5)
        button.BackgroundTransparency=1
        button.AutoButtonColor=false
        button.Image="rbxassetid://111242653049471"
        button.ScaleType=Enum.ScaleType.Fit
        button.Active=true
        button.Interactable=false
        button.Parent=clone
        local ray=Instance.new("ImageLabel")
        ray.Size=UDim2.fromScale(1,1)
        ray.BackgroundTransparency=1
        ray.Image="rbxassetid://83866544071930"
        ray.ScaleType=Enum.ScaleType.Fit
        ray.Parent=button
        hoverButton(button,button,ray)
		local paintButton = layer(clone, button)
		paintButton(0)
		clone.Parent = gui
		task.spawn(function()
			pcall(content.PreloadAsync, content, {clone})
		end)
		local function usable()
			return not portal.hasRequirements or open(portal.id)
		end
		local near=false
		local function activate()
			local root=rootPart()
			if root and near and button.Interactable and usable() and distance(part,portal,root.Position)<=33 then
				send(request,portal.id)
			end
		end
		table.insert(state.links,button.Activated:Connect(activate))
		local advancePortal=animate()
		local sleepUntil=0
		state.update=function(root,dt)
			local now=os.clock()
			if now<sleepUntil then return end
			local range=math.huge
			if root and anchor.Parent then
				if anchor:IsA("Attachment") then
					range=(root.Position-anchor.WorldPosition).Magnitude
				else
					range=distance(part,portal,root.Position)
				end
			end
			local allowed=usable()
			local heading,lift,hint,opacity,inside=advancePortal(range,allowed,dt)
            if opacity>0 then button.Position=UDim2.fromScale(.5,.5+math.sin(now*3.8)*.021) end
			near=inside
			local visible=heading>0 and updateBoard(lift,hint,clone)
			if not visible and state.preview.Enabled then state.preview.Enabled=false end
			paintTitle(visible and heading or 0)
			paintButton(visible and opacity or 0)
			local enabled=visible and near and allowed and opacity>=0.6
			if button.Interactable~=enabled then button.Interactable=enabled end
			if heading==0 and range>70 then sleepUntil=now+0.1 end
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
			if node:IsA("ParticleEmitter") and not emitter then rebuild() return end
			if node:IsA("BillboardGui") and node.Name == (portal.previewName or defaults.previewName) and not state.originals[node] then rebuild() end
		end))
		table.insert(state.links, part.DescendantRemoving:Connect(function(node)
			if state.originals[node] or node == anchor or node == focus or node == emitter then rebuild() end
		end))
	end

	for _, portal in ipairs(config.Portals) do
		names[portal.guiPartName] = portal
		local part = workspace:FindFirstChild(portal.guiPartName, true)
		if part then schedule(part) end
	end
	workspace.DescendantAdded:Connect(function(node)
		if not names[node.Name] and not node:IsA("BillboardGui") and not node:IsA("GuiButton") and not node:IsA("Attachment") then return end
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
	run:BindToRenderStep("AscensionPortals44",Enum.RenderPriority.Camera.Value+1,function(dt)
		motion.goals44=nil
		local root = rootPart()
		for _, state in pairs(controllers) do state.update(root, math.min(dt,0.1)) end
	end)
end
