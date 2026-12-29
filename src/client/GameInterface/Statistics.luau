return function()
	local players = game:GetService("Players")
	local shared = game:GetService("ReplicatedStorage")
	local run = game:GetService("RunService")
	local config = require(shared:WaitForChild("GameConfig"))
	local template = shared:WaitForChild("Stats")
	local animate = require(script.Parent:WaitForChild("Gradients"))
	    -- Local rendering for every nearby character. Only the total is replicated.
    local function dock(v,pad)
        local x,y,z=v.X,v.Y,v.Z
        if x<102.9-pad or x>205+pad or z<6158-pad or z>6203+pad or y< -4 or y>41 then return false end
        if x>=183.8-pad and x<=204.4+pad and z>=6158.4-pad and z<=6193.2+pad then return y<13 end
        if x>=156-pad and x<=185+pad and math.abs(z-6175.8)<=5.7+pad then return y<13 end
        local floorY
        if x<=147.7+pad and math.abs(z-6197.8)<=5.2+pad then
            floorY=28-math.clamp(x-103.3,0,12.1)*.66-math.clamp(x-125.4,0,12.2)*.66
        elseif math.abs(x-142.6)<=5.2+pad and z>=6170.7-pad and z<=6193.2+pad then
            floorY=12-math.clamp(6192.8-z,0,12)*.66
        elseif x>=147.3-pad and x<=157+pad and math.abs(z-6175.8)<=5.2+pad then
            floorY=4-math.clamp(x-147.5,0,9)*.65
        end
        return floorY~=nil and y>=floorY-1.5 and y<=floorY+13
    end
    local function showShell(e,total)
        local b=e.shell
        if not b then
            b=Instance.new("BillboardGui")
            b.Name="PierBalance"
            b.Adornee=e.head
            b.Enabled=false
            b.Size=UDim2.fromOffset(290,64)
            b.StudsOffsetWorldSpace=Vector3.new(0,2.6,0)
            b.LightInfluence=0
            b.MaxDistance=65
            b.AlwaysOnTop=true
            local row=Instance.new("UIListLayout")
            row.FillDirection=Enum.FillDirection.Horizontal
            row.VerticalAlignment=Enum.VerticalAlignment.Center
            row.HorizontalAlignment=Enum.HorizontalAlignment.Center
            row.SortOrder=Enum.SortOrder.LayoutOrder
            row.Padding=UDim.new(0,5)
            row.Parent=b
            local badge=Instance.new("ImageLabel")
            badge.BackgroundTransparency=1
            badge.Size=UDim2.fromOffset(50,50)
            badge.Image="rbxassetid://73094229975806"
            badge.ScaleType=Enum.ScaleType.Fit
            badge.Parent=b
            local text=Instance.new("TextLabel")
            text.BackgroundTransparency=1
            text.LayoutOrder=2
            text.Font=Enum.Font.FredokaOne
            text.TextColor3=Color3.fromRGB(255,183,211)
            text.TextSize=42
            text.AutoLocalize=false
            local outline=Instance.new("UIStroke")
            outline.Color=Color3.fromRGB(62,23,57)
            outline.Thickness=4
            outline.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
            outline.Parent=text
            text.Parent=b
            e.pic,e.edge=badge,outline
            e.number=text
            e.shell=b
            b.Parent=e.root
        end
        if e.balance~=total then
            e.balance=total
            local n=total
            local unit=0
            while n>=999.95 and unit<5 do n=n/1000 unit=unit+1 end
            local str=unit==0 and tostring(n) or (string.format("%.1f",n):gsub("%.0$",""))..({"K","M","B","T","Qa"})[unit]
            local width=game:GetService("TextService"):GetTextSize(str,42,Enum.Font.FredokaOne,Vector2.new(1024,64)).X
            e.shellWidth=width
            e.shellSize=nil
            e.number.Text=str
        end
        if not b.Enabled then b.Enabled=true end
    end
    local function zone(e,point,range,dt)
        e.nextZone=(e.nextZone or 0)-dt
        if e.nextZone<=0 then
            e.nextZone=.05
            e.atDock=dock(point,e.atDock and .65 or 0)
        end
        local wanted=e.atDock and e.total~=nil and range<65
        local v=math.clamp((e.pierFade or 0)+(wanted and 1 or -1)*dt/.31,0,1)
        e.pierFade=v
        local fade=math.min(1,v/.53)
        local alpha=math.clamp((v-.43)/.57,0,1)
        if alpha>0 and e.total~=nil then
            local nextTotal=e.total
            if not e.shell or not e.shell.Enabled then e.currentShell=nextTotal end
            if e.currentShell~=nextTotal then
                local diff=nextTotal-e.currentShell
                e.currentShell=math.abs(diff)<.6 and nextTotal or e.currentShell+diff*(1-math.exp(-19*dt))
            end
            showShell(e,math.floor(e.currentShell+.5))
            local strength=alpha*alpha*(3-2*alpha)
            local zoom=math.clamp(26/math.max(1,range),.66,1)
            local opacity=strength*math.clamp((65-range)/8,0,1)
            if e.opacity~=opacity then
                e.opacity=opacity
                e.number.TextTransparency=1-opacity
                e.pic.ImageTransparency=1-opacity
                e.edge.Transparency=1-opacity
            end
            local size=math.floor(42*zoom*(.88+.12*strength)+.5)
            if size~=e.shellSize then
                e.shellSize=size
                e.number.TextSize=size
                e.edge.Thickness=size*.095
                local side=math.floor(size*1.19+.5)
                e.pic.Size=UDim2.fromOffset(side,side)
                e.number.Size=UDim2.fromOffset(math.min(226,e.shellWidth*size/42+10),62)
            end
            if e.lift~=strength then
                e.lift=strength
                e.shell.StudsOffsetWorldSpace=Vector3.new(0,2.27+.33*strength,0)
            end
        elseif e.shell and e.shell.Enabled then e.shell.Enabled=false end
        return fade*fade*(3-2*fade)
    end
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
		if entry.shell then entry.shell:Destroy() end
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
		entry.total=player:GetAttribute("PierShellTotal")
        listen(player:GetAttributeChangedSignal("PierShellTotal"),function()
            entry.total=player:GetAttribute("PierShellTotal")
        end)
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
                    if entry.shell then entry.shell.Enabled=false end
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
		fade=1-(1-fade)*(1-cover)*(1-zone(entry,point,range,dt))
		local bounds=entry.gui.AbsoluteSize
		local size=math.max(1,math.floor(math.min(bounds.X/15.5,bounds.Y*0.115)))
		if entry.size~=size then
			entry.size=size
			for _,row in pairs(entry.rows) do row.label.TextSize=size end
		end
		local enabled = far < 1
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