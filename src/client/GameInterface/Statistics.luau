return function()
	local players = game:GetService("Players")
	local shared = game:GetService("ReplicatedStorage")
	local run = game:GetService("RunService")
	local config = require(shared:WaitForChild("GameConfig"))
	local template = shared:WaitForChild("Stats")
	local animate = require(script.Parent:WaitForChild("Gradients"))
	local entries = {}
	local visible = {}
	local motion = require(script.Parent:WaitForChild("BillboardMotion"))
	local function compact(raw)
		if raw=="0" then return "0" end
		local unit=math.max(0,math.floor((#raw-7)/3))
		local cut=#raw-6-3*unit
		local suffix=unit==0 and "" or config.Suffixes[unit] or ("e"..unit*3)
		local digits=string.rep("0",math.max(0,1-cut))..raw
		cut=math.max(1,cut)
		local tail=digits:sub(cut+1,cut+2):gsub("0+$","")
		if digits:sub(1,cut)=="0" and tail=="" then return "<0.01" end
		return digits:sub(1,cut)..(tail=="" and "" or "."..tail)..suffix
	end
	local function remove(player)
		local entry = entries[player]
		if not entry then return end
		entries[player] = nil
		visible[entry] = nil
		for _, link in ipairs(entry.links) do link:Disconnect() end
		entry.gui:Destroy()
	end

	local function bind(player, root, head, data)
		local gui = template:Clone()
		gui.Enabled = false
		gui.Adornee = root
		gui.Size=UDim2.fromScale(17,13)
		gui.MaxDistance = 105
		gui.ClipsDescendants = false
		gui.LightInfluence = 0
		local original = gui.StudsOffsetWorldSpace
		local entry = {
			root = root, head = head, data = data, gui = gui,
			links = {}, rows = {}, height = root.Position.Y, offset = original,
			view = motion.capture(gui), track = motion.track(), lastY = nil, player = player
		}
		local function listen(signal, fn)
			table.insert(entry.links, signal:Connect(fn))
		end
		local function scale()
			local lift = 0.5 * (root.Size.Y + head.Size.Y)
			entry.offset = original + Vector3.new(0, lift, 0)
			gui.StudsOffsetWorldSpace = entry.offset
			entry.lastY = nil
		end
		scale()
		listen(root:GetPropertyChangedSignal("Size"), scale)
		listen(head:GetPropertyChangedSignal("Size"), scale)
		for index,name in ipairs(config.Currencies) do
			local label = gui:FindFirstChild(name, true)
			if label and label:IsA("TextLabel") then
				label.TextScaled=false
				label.TextWrapped=false
				label.AutoLocalize=false
				label.AutomaticSize=Enum.AutomaticSize.None
				label.TextTruncate=Enum.TextTruncate.None
				label.TextXAlignment=Enum.TextXAlignment.Center
				label.TextYAlignment=Enum.TextYAlignment.Center
				label.AnchorPoint=Vector2.zero
				label.Position=UDim2.fromScale(0,(index-1)*0.15)
				label.Size=UDim2.fromScale(1,0.15)
				label.TextSize=1
				label.Text=""
				local row = {label = label, prefix = name .. " = "}
				entry.rows[name] = row
				if name == "UltraPrestige" then animate(label:FindFirstChildWhichIsA("UIGradient")) end
			end
		end
		local function refresh(name)
			local row = entry.rows[name]
			if not row then return end
			local stat = data:FindFirstChild(name)
			local value = stat and stat:IsA("NumberValue") and player:GetAttribute("EconomyReady") and stat.Value
			if type(value) ~= "number" or value ~= value or value < 0 or value >= math.huge then
				row.current, row.target = nil, nil
				row.label.Text = row.prefix .. "..."
				row.last = nil
				return
			end
			if not row.current or value <= row.current or not visible[entry] or value > row.current * 10 then
				row.current = value
			end
			row.exact=stat:GetAttribute("Exact")
			row.target = value
			row.dirty = true
			entry.dirty = true
		end
		local function observe(stat)
			local name = stat.Name
			if not entry.rows[name] or not stat:IsA("NumberValue") then return end
			listen(stat.Changed, function() refresh(name) end)
			listen(stat:GetAttributeChangedSignal("Exact"),function() refresh(name) end)
		end
		local function refreshAll()
			for name in pairs(entry.rows) do refresh(name) end
		end
		listen(player:GetAttributeChangedSignal("EconomyReady"), refreshAll)
		listen(data.ChildAdded, function(stat)
			observe(stat)
			refresh(stat.Name)
		end)
		listen(data.ChildRemoved, function(stat) refresh(stat.Name) end)
		for _, stat in ipairs(data:GetChildren()) do observe(stat) end
		refreshAll()
		gui.Parent = root
		entries[player] = entry
		return entry
	end

	local function scan(position)
		for _, player in ipairs(players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local head = character and character:FindFirstChild("Head")
			local data = player:FindFirstChild("PlayerData")
			local entry = entries[player]
			if entry and (entry.root ~= root or entry.head ~= head or entry.data ~= data or entry.gui.Parent ~= root) then
				remove(player)
				entry = nil
			end
			if root and head and data and root:IsDescendantOf(workspace) then
				local distance = (root.Position-position).Magnitude
				if distance <= 104 then
					entry = entry or bind(player, root, head, data)
					if not visible[entry] then
						entry.height = root.Position.Y
						visible[entry] = true
					end
				elseif entry and distance > 115 then
					remove(player)
				elseif entry then
					visible[entry] = nil
					entry.gui.Enabled = false
				end
			elseif entry then
				remove(player)
			end
		end
	end

	local function render(entry, position, dt, tickText, blend)
		local root = entry.root
		local point = root.Position
		local range = (point-position).Magnitude
		local far = math.clamp((range-87)/13, 0, 1)
		local amount
		if entry.player == players.LocalPlayer then
			amount = motion.player.value
		else
			amount = motion.advance(entry.track, entry.player:GetAttribute("IsPressing"), dt)
		end
		local fade = 1-(1-far)*(1-0.35*amount)
		local board=motion.goals44
		local hide=0
		if board and entry.player==players.LocalPlayer then
			local camera=workspace.CurrentCamera
			local center=camera:WorldToViewportPoint(point+entry.offset+Vector3.new(0,2.5*amount,0)+camera.CFrame:VectorToWorldSpace(entry.gui.StudsOffset))
			local size=entry.gui.AbsoluteSize
			local margin=(entry.cover or 0)>0.5 and 10 or 3
			if center.Z>0 and math.abs(center.X-board.x)<board.half+size.X/2+margin
				and center.Y+size.Y/2+margin>board.top and center.Y-size.Y/2-margin<board.bottom then hide=1 end
		end
		local cover=entry.cover or 0
		cover=cover+(hide-cover)*(1-math.exp(-18*dt))
		if math.abs(hide-cover)<0.002 then cover=hide end
		entry.cover=cover
		fade=1-(1-fade)*(1-cover)
		local bounds=entry.gui.AbsoluteSize
		local size=math.max(1,math.floor(math.min(bounds.X/15.5,bounds.Y*0.115)))
		if entry.size~=size then
			entry.size=size
			for _,row in pairs(entry.rows) do row.label.TextSize=size end
		end
		local enabled = far < 1 and not players.LocalPlayer:GetAttribute("HarborTalking")
		if entry.gui.Enabled ~= enabled then entry.gui.Enabled = enabled end
		if not enabled then return end
		local delta = entry.height - point.Y
		local correction = 0
		if math.abs(delta) < 0.4 and math.abs(root.AssemblyLinearVelocity.Y) < 2 then
			correction = delta * math.exp(-17*dt)
			if math.abs(correction) < 0.002 then correction = 0 end
		end
		entry.height = point.Y + correction
		local y = 2.5*amount + correction
		if entry.lastY ~= y then
			entry.lastY = y
			entry.gui.StudsOffsetWorldSpace = entry.offset + Vector3.new(0,y,0)
		end
		motion.paint(entry.view, fade, math.clamp((range-5)/65,0,1))
		if not tickText and not entry.dirty then return end
		entry.dirty = false
		for _, row in pairs(entry.rows) do
			if row.target and (row.dirty or tickText and row.target ~= row.current) then
				local diff = row.target - row.current
				if diff <= math.max(0.005,row.target*0.00001) then
					row.current = row.target
				elseif tickText then
					row.current = row.current + diff*blend
				end
				local text=config.FormatNumber(row.current)
				if row.exact then
					if row.cached~=row.exact then
						row.cached=row.exact
						row.caption=compact(row.exact)
					end
					if row.current==row.target or config.ParseShorthand(text)>=row.target then text=row.caption end
				end
				if row.last ~= text then
					row.last = text
					row.label.Text = row.prefix .. text
				end
				row.dirty = false
			end
		end
	end

	players.PlayerRemoving:Connect(remove)
	local elapsed, age = 0, 1
	run:BindToRenderStep("PrestigeStatMotion", Enum.RenderPriority.Camera.Value+2, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then return end
		local position = camera.CFrame.Position
		age = age + dt
		if age >= 0.15 then
			age = 0
			scan(position)
		end
		elapsed = elapsed + dt
		local tickText = elapsed >= 1/30
		local blend = tickText and 1-math.exp(-22*elapsed) or 0
		if tickText then elapsed = 0 end
		for entry in pairs(visible) do
			if entry.root.Parent and entry.gui.Parent == entry.root then
				render(entry, position, dt, tickText, blend)
			end
		end
	end)
end