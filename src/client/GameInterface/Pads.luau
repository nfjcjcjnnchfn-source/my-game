return function()
	local animate = require(script.Parent:WaitForChild("Gradients"))
	local motion = require(script.Parent:WaitForChild("BillboardMotion"))
	local shared = game:GetService("ReplicatedStorage")
	local player = game:GetService("Players").LocalPlayer
	local rules = require(shared:WaitForChild("PadRules"))
	local event = shared:WaitForChild("ButtonEvent")
	local tags = game:GetService("CollectionService")
	local tweens = game:GetService("TweenService")
	local tracked = {}
	local tag = "AscensionSpawn44"
	local function detach(part)
		local entry=tracked[part]
		if not entry then return end
		tracked[part]=nil
		for _,link in ipairs(entry.links) do link:Disconnect() end
		if entry.tween then entry.tween:Cancel() end
	end
	local function bind(part)
		if tracked[part] or not part:IsA("BasePart") then return end
		local entry={links={},hits={}}
		tracked[part]=entry
		local function paint()
			local decal=part:FindFirstChild("Decal")
			if not decal or not decal:IsA("Decal") then return end
			local on=next(entry.hits)~=nil
			if entry.on==on and entry.decal==decal then return end
			if entry.tween then entry.tween:Cancel() end
			entry.decal,entry.on=decal,on
			entry.tween=tweens:Create(decal,TweenInfo.new(0.3),{Color3=on and Color3.new(1,1,1) or Color3.new()})
			entry.tween:Play()
		end
		entry.paint=paint
		entry.links={
			part.Touched:Connect(function(hit)
				if player.Character and hit:IsDescendantOf(player.Character) then entry.hits[hit]=true paint() end
			end),
			part.TouchEnded:Connect(function(hit)
				if entry.hits[hit] then entry.hits[hit]=nil paint() end
			end),
			part.ChildAdded:Connect(paint)
		}
		paint()
	end
	tags:GetInstanceAddedSignal(tag):Connect(bind)
	tags:GetInstanceRemovedSignal(tag):Connect(detach)
	for _,part in ipairs(tags:GetTagged(tag)) do bind(part) end
	player.CharacterRemoving:Connect(function()
		for _,entry in pairs(tracked) do table.clear(entry.hits) entry.paint() end
	end)
	local function sound(id, loop)
		local item = Instance.new("Sound")
		item.SoundId = "rbxassetid://" .. id
		item.Looped = loop
		item.Volume = loop and 0.5 or 1
		item.Parent = game:GetService("SoundService")
		return item
	end
	local hum = sound("136997066809686", true)
	script.Destroying:Connect(function() hum:Destroy() end)
	local pads, nearby = {}, {}
	local decimal = require(shared:WaitForChild("AscensionDecimal"))
	local balance = require(shared:WaitForChild("AscensionBalance"))
	local values = {}
	local config = require(shared:WaitForChild("GameConfig"))
	local function display(raw,exact)
		local unit=math.max(0,math.floor((#raw-7)/3))
		local scale=6+3*unit
		local padded=string.rep("0",math.max(0,scale+1-#raw))..raw
		local split=#padded-scale
		local whole=padded:sub(1,split)
		local fraction=padded:sub(split+1)
		if not exact then
			local places=unit>0 and 1 or 2
			if whole=="0" and raw~="0" then
				places=math.max(places,fraction:find("[1-9]") or 2)
			end
			local digits=whole..fraction:sub(1,places)
			if fraction:sub(places+1,places+1)>="5" then
				digits=tostring(tonumber(digits)+1)
				digits=string.rep("0",math.max(0,places+1-#digits))..digits
			end
			whole=digits:sub(1,-places-1)
			fraction=digits:sub(-places)
			if whole=="1000" then
				unit=unit+1
				whole,fraction="1",""
			end
		end
		fraction=fraction:gsub("0+$","")
		local suffix=unit==0 and "" or config.Suffixes[unit] or ("e"..tostring(unit*3))
		return whole..(fraction=="" and "" or "."..fraction)..suffix
	end
	local function caption(raw,title)
		return "+"..display(raw).." "..title
	end
	local function layout(info,gui)
		local gain=info.gainLabel
		if not gain then return end
		local pad=info.pad
		local base=gui:FindFirstChild("BaseReward49")
		if not base then
			base=Instance.new("TextLabel")
			base.Name="BaseReward49"
			base.BackgroundTransparency=1
			base.FontFace=gain.FontFace
			base.TextScaled=true
			base.TextColor3=Color3.fromRGB(222,233,248)
			base.TextStrokeTransparency=0.18
			base.TextStrokeColor3=Color3.fromRGB(10,15,22)
			base.AutoLocalize=false
			base.ZIndex=gain.ZIndex
			base.Parent=gui
		end
		gui.Size=UDim2.fromScale(17.5,3.7)
		gain.AnchorPoint=Vector2.zero
		gain.Position=UDim2.fromScale(0,0)
		gain.Size=UDim2.fromScale(1,0.39)
		base.Size=UDim2.fromScale(0.9,0.245)
		base.Position=UDim2.fromScale(0.05,0.402)
		info.baseLabel=base
		base.Text="Base: +"..display(pad.amount,true).." "..info.title
		local price=info.priceLabel
		if price then
			price.Visible=pad.lane~=1 or pad.need~="0"
			price.AnchorPoint=Vector2.zero
			price.Position=UDim2.fromScale(0.03,0.68)
			price.Size=UDim2.fromScale(0.94,0.27)
			price.AutoLocalize=false
			if pad.reserve then
				price.Text="Need "..display(pad.need,true).." Super + "..display(pad.reserve,true).." Ultra"
			elseif pad.lane>1 then
				price.Text="For "..display(pad.need,true).." "..pad.source:gsub("(%l)(%u)","%1 %2")
			end
		end
	end
	local signKeys = {"Prestige","MegaPrestige","SuperPrestige","UltraPrestige"}
	local previousPass,revision,factors,seaRevision,lastCashBonus = 0,0
	local function updateSigns(data,position)
		if not data then return end
		local pass = balance.pass(player)
		local nextSea=player:GetAttribute('OceanRevision')
		local cashBonus = balance.cashBonus(player)
		local dirty = pass ~= previousPass or not factors or seaRevision~=nextSea or cashBonus ~= lastCashBonus
		lastCashBonus = cashBonus
		for _,key in ipairs(signKeys) do
			local stat = data:FindFirstChild(key)
			local value = stat and stat:GetAttribute("Exact")
			if not value then return end
			if values[key] ~= value then values[key] = value dirty = true end
		end
		if dirty then
			factors = balance.boosts(values,pass,player)
			seaRevision=nextSea
			previousPass = pass
			revision = revision+1
		end
		for button,info in pairs(nearby) do
			if info.gainLabel and info.revision ~= revision then
				local amount = balance.reward(info.pad,factors)
				if amount then
					info.revision = revision
					info.gainLabel.Text=caption(amount,info.title)
				end
			end

		end
	end
	local groups={}
	local paletteOff=Color3.fromRGB(44,51,68)
	local transition=TweenInfo.new(0.24,Enum.EasingStyle.Sine,Enum.EasingDirection.Out)
	local white=Color3.new(1,1,1)
	local capColors={
		MegaPrestige=Color3.fromRGB(255,32,40),
		SuperPrestige=Color3.fromRGB(255,218,22),
		UltraPrestige=Color3.fromRGB(216,60,255)
	}
	local inactive={
		MegaPrestige=Color3.fromRGB(174,55,62),
		SuperPrestige=Color3.fromRGB(184,150,44)
	}
	local accents={
		MegaPrestige=Color3.fromRGB(255,104,104),
		SuperPrestige=Color3.fromRGB(255,242,125),
		UltraPrestige=Color3.fromRGB(245,154,255)
	}
	local function prepareSurface(part,award)
		local shell=part:FindFirstChild("Base")
		local cap=shell and shell:FindFirstChild("Cap")
		if not cap then return end
		local tint=capColors[award] or part.Color
		local surface={cap=cap,solar=award=="SuperPrestige",parts={},rest={},color=tint,dim=inactive[award] or tint:Lerp(paletteOff,0.62),
			accent=tint:Lerp(white,0.57),muted=tint:Lerp(paletteOff,0.38)}
		local function add(mesh)
			local offset=mesh and mesh:GetAttribute("Rest51")
			if not offset then return false end
			table.insert(surface.parts,mesh)
			table.insert(surface.rest,offset)
			return true
		end
		if not add(cap) then return end
		surface.ring=cap:FindFirstChild("Ring")
		if surface.ring then
			if not add(surface.ring) then return end
		else
			surface.arcs={}
			surface.gems={}
			for i=1,4 do
				local arc=cap:FindFirstChild("Ring"..i)
				local gem=cap:FindFirstChild("Gem"..i)
				if not add(arc) or not add(gem) then return end
				surface.arcs[i],surface.gems[i]=arc,gem
			end
		end
		return surface
	end
	local function pressSurface(button,info,amount)
		local surface=info.surface
		if not surface or info.depth==amount then return end
		info.depth=amount
		local origin=button.CFrame-Vector3.new(0,amount*0.075,0)
		for i,mesh in ipairs(surface.parts) do
			if mesh.Parent then mesh.CFrame=origin*surface.rest[i] end
		end
	end
	local function paint(mesh,color,lit)
		if not mesh.Parent then return end
		local material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
		if mesh.Material~=material then mesh.Material=material end
		if mesh.Color~=color then mesh.Color=color end
	end
	local amber=Color3.fromRGB(160,88,11)
	local function idle(surface,enabled)
		if surface.ring then
			paint(surface.ring,enabled and surface.accent or surface.muted,enabled)
			return
		end
		surface.low=surface.solar and amber or (enabled and surface.color:Lerp(paletteOff,0.45) or surface.dim)
		for i=1,4 do
			paint(surface.arcs[i],surface.low,false)
			paint(surface.gems[i],surface.low,false)
		end
	end
	local function illuminate(button,info,enabled,animate)
		local surface=info.surface
		if not surface or not surface.cap.Parent then return end
		if info.lit==enabled and (animate or not info.tween) then return end
		local changed=info.lit~=nil and info.lit~=enabled
		info.lit=enabled
		if info.tween then info.tween:Cancel() info.tween=nil end
		local cap=surface.cap
		cap.Material=enabled and not surface.solar and Enum.Material.Neon or Enum.Material.SmoothPlastic
		idle(surface,enabled)
		local color=enabled and surface.color or surface.dim
		if surface.arcs and enabled and info.pad.award=="UltraPrestige" then color=color:Lerp(paletteOff,0.16) end
		surface.home=color
		if animate and changed and enabled then
			info.tween=tweens:Create(cap,transition,{Color=color})
			info.tween:Play()
		else
			cap.Color=color
		end
	end
	local function untrack(part,info)
		if not info then return end
		local group=groups[info.pad.source]
		if group then group.buttons[part]=nil end
		if info.tween then info.tween:Cancel() info.tween=nil end
	end
	local function track(part,info)
		local name=info.pad.source
		local group=groups[name]
		if not group then
			group={buttons={}}
			groups[name]=group
		end
		group.buttons[part]=info
		group.dirty=true
		local data=player:GetAttribute("EconomyReady") and player:FindFirstChild("PlayerData")
		illuminate(part,info,rules.canUse(data,info.pad)==true,false)
	end
	local lastData,lastWorld,lastFinal,lastReserve,lastPin
	local function refreshLights(data)
		local world=player:GetAttribute("Portal_"..balance.worldPortal)
		local final=balance.finalPortal~="" and player:GetAttribute("Portal_"..balance.finalPortal)
		local ultra=data and data:FindFirstChild("UltraPrestige")
		local reserve=ultra and ultra:GetAttribute("Exact")
		if lastReserve~=reserve then
			lastReserve=reserve
			if groups.SuperPrestige then groups.SuperPrestige.dirty=true end
		end
		local pinned=data and data:GetAttribute("BeachPinned")==true
		if lastPin~=pinned then
			lastPin=pinned
			if groups.Cash then groups.Cash.dirty=true end
		end
		local reset=data~=lastData or world~=lastWorld or final~=lastFinal
		lastData,lastWorld,lastFinal=data,world,final
		for name,group in pairs(groups) do
			local stat=data and data:FindFirstChild(name)
			local value=stat and stat:GetAttribute("Exact")
			if reset or group.dirty or group.value~=value then
				group.value,group.dirty=value,false
				for button,info in pairs(group.buttons) do
					local enabled=value~=nil and value~=false and balance.allowed(player,info.pad) and balance.afford(info.pad,value,reserve,pinned)
					illuminate(button,info,enabled,nearby[button]==info)
				end
			end
		end
	end
	local function register(part)
		local previous=pads[part]
		untrack(part,previous)
		local pad = rules.read(part)
		if not pad then
			if previous or part:GetAttribute("EconomyTier")~=nil then
				illuminate(part,{surface=prepareSurface(part)},false,false)
			end
			if previous and previous.gui then previous.gui.Enabled = false end
			pads[part],nearby[part] = nil,nil
			return
		end
		local gui = part:FindFirstChildWhichIsA("BillboardGui")
		local info = {pad = pad, gui = gui, track = previous and previous.track or motion.track()}
		if previous then
			info.on,info.emitters,info.socket = previous.on,previous.emitters,previous.socket
			info.untilTime = previous.untilTime
		end
		info.surface=prepareSurface(part,pad.award)
		pressSurface(part,info,info.track.value)
		track(part,info)
		if gui then
			info.base = previous and previous.gui == gui and previous.base or gui.StudsOffset
			gui.MaxDistance = 140
			if not previous or gui ~= previous.gui then gui.Enabled = false end
			for _,label in ipairs(gui:GetDescendants()) do
				if label:IsA("TextLabel") and label.Name~="BaseReward49" then
					if label.Text:match("^%s*%+") then
						info.gainLabel = label
						info.title = pad.award:gsub("(%l)(%u)","%1 %2")
					else
						info.priceLabel=label
						if pad.lane == 1 and pad.need~="0" then
							info.costLabel = label
							info.costText=pad.need=="0" and "World 2" or "(Requires "..display(pad.need,true).." Cash)"
						end
					end
				end
			end
			if pad.index==30 and pad.lane==1 and info.gainLabel and not info.priceLabel then
				local label=Instance.new("TextLabel")
				label.Name="BeachPrice"
				label.BackgroundTransparency=1
				label.FontFace=info.gainLabel.FontFace
				label.TextScaled=true
				label.TextColor3=Color3.fromRGB(142,255,134)
				label.TextStrokeTransparency=0.1
				label.Text="(Requires "..display(pad.need,true).." Cash)"
				info.priceLabel,info.costLabel,info.costText=label,label,label.Text
				label.Parent=gui
			end
			layout(info,gui)
			info.view = motion.capture(gui)
			info.phase=previous and previous.phase or 0
			for i,row in ipairs(info.view.labels) do
				if row.node==info.baseLabel then
					table.remove(info.view.labels,i)
					break
				end
			end
			if pad.award == "UltraPrestige" then
				for _, node in ipairs(gui:GetDescendants()) do
					if node:IsA("UIGradient") and node.Parent:IsA("TextLabel") then animate(node,part) end
				end
			end
		end
		if nearby[part] then nearby[part] = info end
		pads[part] = info
	end
	local queued = {}
	local function changed(item)
		if item.Name=="BaseReward49" then return end
		if item.Name ~= "Button" and not item:IsA("MeshPart") and not item:IsA("ValueBase") and not item:IsA("BillboardGui") and not item:IsA("TextLabel") and not item:IsA("UIStroke") and not item:IsA("UIGradient") then return end
		local part = item.Name=="Button" and item or item:FindFirstAncestor("Button")
		if not part or not part:IsA("BasePart") or part:GetAttribute("Ascension51")~=true or queued[part] then return end
		queued[part] = true
		task.defer(function()
			queued[part] = nil
			if part:IsDescendantOf(workspace) then
				register(part)
				if not pads[part] then
					task.delay(0.35,function()
						if not pads[part] and part:IsDescendantOf(workspace) then register(part) end
					end)
				end
			end
		end)
	end
	workspace.DescendantAdded:Connect(changed)
	workspace.DescendantRemoving:Connect(function(item)
		if item:IsA("MeshPart") then
			local button=item:FindFirstAncestor("Button")
			local info=button and pads[button]
			if info and info.surface and table.find(info.surface.parts,item) then
				if info.tween then info.tween:Cancel() info.tween=nil end
				info.surface=nil
			end
		elseif item:IsA("ParticleEmitter") and item.Name == "Main" then
			local button = item:FindFirstAncestorWhichIsA("BasePart")
			local info = button and pads[button]
			if info then info.socket,info.emitters,info.on = nil,nil,nil end
		elseif pads[item] then
			untrack(item,pads[item])
			pads[item],nearby[item] = nil,nil
		end
	end)
	local group = workspace:WaitForChild("Buttons")
	local scope = group:WaitForChild("Pads")
	for _, item in ipairs(scope:GetDescendants()) do
		if item.Name == "Button" and item:IsA("BasePart") and item:GetAttribute("Ascension51")==true then register(item) end
	end

	local rgb = Color3.fromRGB
	local colors = {
		Cash = {rgb(48,236,108),rgb(116,255,171)},
		Prestige = {rgb(49,139,255),rgb(89,224,255)},
		MegaPrestige = {rgb(251,56,86),rgb(255,133,66)},
		SuperPrestige = {rgb(255,177,20),rgb(255,240,74)},
		UltraPrestige = {rgb(170,69,255),rgb(255,72,182)}
	}
	local rates = {S=18,Aura=16,Aura2=10,G1=8,G2=8}
	local counts = {S=5,Aura=4,Aura2=3,G1=2,G2=2}
	local pool,attachment,activeColor = {},nil,nil
	local occupiedUntil = 0
	local lifetimes={}
	local function release()
		if attachment then attachment:Destroy() end
		attachment,activeColor,occupiedUntil = nil,nil,0
		table.clear(pool)
		table.clear(lifetimes)
	end
	local function prepare(root)
		if attachment and attachment.Parent ~= root then release() end
		if not root then return false end
		if attachment then return true end
		local template = shared:FindFirstChild("G")
		if not template then return false end
		attachment = template:Clone()
		for _,emitter in ipairs(attachment:GetDescendants()) do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = false
				emitter.Rate = math.min(emitter.Rate,rates[emitter.Name] or 6)
				emitter.LightInfluence = 0
				emitter.LightEmission = math.min(emitter.LightEmission,0.22)
				lifetimes[emitter]=emitter.Lifetime
				table.insert(pool,emitter)
			end
		end
		attachment.Parent = root
		return true
	end
	local function tint(emitter,name)
		local pair = colors[name]
		local spark = emitter.Name == "S" or emitter.Name == "Aura2"
		emitter.Color = spark and ColorSequence.new(pair[2],pair[1]) or ColorSequence.new(pair[1],pair[2])
	end
	local function particles(root,name)
		if attachment and attachment.Parent ~= root then release() end
		if os.clock() < occupiedUntil or activeColor == name then return end
		if name and not prepare(root) then return end
		for _,emitter in ipairs(pool) do
			if name then
				emitter.Lifetime=lifetimes[emitter]
				tint(emitter,name)
			end
			emitter.Enabled = name ~= nil
		end
		activeColor = name
	end
	local function pulse(root,name)
		if not colors[name] or not prepare(root) then return end
		activeColor = nil
		occupiedUntil = os.clock()+0.72
		for _,emitter in ipairs(pool) do
			emitter.Enabled = false
			emitter:Clear()
			local life=lifetimes[emitter]
			emitter.Lifetime=NumberRange.new(math.max(0.65,life.Min),math.max(0.85,life.Max))
			tint(emitter,name)
			emitter:Emit(counts[emitter.Name] or 1)
		end
	end
	local function padEmitters(part,info)
		local socket = part:FindFirstChild("MainA")
		if not socket then return end
		if info.socket == socket and info.emitters and #info.emitters == 3 then return info.emitters end
		local list = {}
		for _,item in ipairs(socket:GetChildren()) do
			if item:IsA("ParticleEmitter") and item.Name == "Main" then
				item.Enabled = false
				if info.pad.reset then
					item.Lifetime = NumberRange.new(0.65,0.85)
					item.LightEmission = 0.58
					item.ZOffset = 0.15
				end
				table.insert(list,item)
			end
		end
		info.socket,info.emitters = socket,list
		return list
	end
	local function setEmitters(part,info,on)
		if info.pad.reset then return end
		if info.on == on or not on and not info.on then return end
		local emitters = padEmitters(part,info)
		if not emitters then return end
		for _,item in ipairs(emitters) do item.Enabled = on end
		if #emitters == 3 or not on then info.on = on end
	end
	player.CharacterRemoving:Connect(release)
	local service=game:GetService("SoundService")
	local voices={}
	local bank={}
	local lineSound="rbxassetid://74527796801453"
	local finalSound="rbxassetid://116607390360374"
	local function voice(id)
		local sound=Instance.new("Sound")
		sound.Name=id==lineSound and "RebirthArc" or "RebirthComplete"
		sound.SoundId=id
		sound.Parent=service
		table.insert(voices,sound)
		return sound
	end
	for i=1,6 do bank[i]=voice(i<=4 and lineSound or finalSound) end
	task.spawn(function()
		local ok,err=pcall(function() game:GetService("ContentProvider"):PreloadAsync(bank) end)
		if not ok then warn(err) end
	end)
	local function play(id,volume,speed)
		local sound
		for _,item in ipairs(voices) do
			if item.SoundId==id and not item.IsPlaying and not item:GetAttribute("Busy") then
				sound=item
				break
			end
		end
		if not sound then
			if #voices>=24 then return end
			sound=voice(id)
		end
		sound:SetAttribute("Busy",true)
		sound.Volume=volume
		sound.PlaybackSpeed=speed
		sound.TimePosition=0
		sound:Play()
		task.delay(0.4,function()
			if sound.Parent then sound:SetAttribute("Busy",nil) end
		end)
	end
	local impulses={0.0026,0.0049,0.0079,0.0122}
	local levels={0.5,0.66,0.83,1.0}
	local pitches={0.85,0.98,1.12,1.28}
	local highlights={
		MegaPrestige=Color3.fromRGB(255,212,227),
		SuperPrestige=Color3.fromRGB(255,251,220),
		UltraPrestige=Color3.fromRGB(173,255,251)
	}
	local shakeTime,amplitude=0,0
	local lastCamera,clean,shifted
	local function restoreCamera()
		if lastCamera and lastCamera==workspace.CurrentCamera and lastCamera.CFrame==shifted then
			lastCamera.CFrame=clean
		end
		lastCamera=nil
	end
	local standing,zoom
	local vr=game:GetService("VRService")
	local function bounds(lo,hi)
		if lo>player.CameraMaxZoomDistance then
			player.CameraMaxZoomDistance=hi
			player.CameraMinZoomDistance=lo
		else
			player.CameraMinZoomDistance=lo
			player.CameraMaxZoomDistance=hi
		end
	end
	local function releaseZoom()
		if not zoom then return end
		local previous=zoom
		zoom=nil
		bounds(previous.min,previous.max)
	end
	local function validView(camera)
		local char=player.Character
		local subject=camera and camera.CameraSubject
		return not vr.VREnabled and camera and camera.CameraType==Enum.CameraType.Custom
			and player.CameraMode~=Enum.CameraMode.LockFirstPerson
			and char and subject and subject:IsA("Humanoid") and subject.Parent==char and subject.Health>0
	end
	local function focus(state,lane,now)
		local camera=workspace.CurrentCamera
		if not validView(camera) then return end
		if zoom and (zoom.camera~=camera or zoom.subject~=camera.CameraSubject) then releaseZoom() end
		if not zoom then
			local distance=(camera.CFrame.Position-camera.Focus.Position).Magnitude
			local lo,hi=player.CameraMinZoomDistance,player.CameraMaxZoomDistance
			if distance<1.2 or hi<=lo then return end
			distance=math.clamp(distance,lo,hi)
			zoom={camera=camera,subject=camera.CameraSubject,min=lo,max=hi,home=distance,value=distance}
		end
		zoom.owner=state
		zoom.from=zoom.value
		zoom.to=math.min(zoom.home,math.max(zoom.min,2.5,zoom.home*(0.82-0.05*(lane-3))))
		zoom.start=now
		zoom.span=0.34
		zoom.done=nil
		bounds(zoom.value,zoom.value)
	end
	local function pullBack(state)
		if not zoom or zoom.owner~=state then return end
		zoom.owner=nil
		zoom.from=zoom.value
		zoom.to=zoom.home
		zoom.start=os.clock()
		zoom.span=0.26
		zoom.done=nil
	end
	local function updateCamera()
		restoreCamera()
		if not zoom then return end
		local camera=workspace.CurrentCamera
		if zoom.done or camera~=zoom.camera or not validView(camera) or camera.CameraSubject~=zoom.subject then
			releaseZoom()
			return
		end
		local t=math.clamp((os.clock()-zoom.start)/zoom.span,0,1)
		local value=zoom.from+(zoom.to-zoom.from)*t*t*(3-2*t)
		if value~=zoom.value then
			zoom.value=value
			bounds(value,value)
		end
		if t==1 and not zoom.owner then zoom.done=true end
	end
	local run=game:GetService("RunService")
	run:BindToRenderStep("RebirthClear62",Enum.RenderPriority.Camera.Value-1,updateCamera)
	run:BindToRenderStep("RebirthShake62",Enum.RenderPriority.Camera.Value+3,function()
		local camera=workspace.CurrentCamera
		local u=(os.clock()-shakeTime)/0.145
		if u>=1 or amplitude==0 or not validView(camera) or player:GetAttribute("NoRebirthShake") then return end
		local envelope=amplitude*math.sin(math.pi*u)^2
		clean=camera.CFrame
		camera.CFrame=clean*CFrame.Angles(envelope*math.sin(8*u),envelope*0.46*math.sin(11*u),0)
		shifted=camera.CFrame
		lastCamera=camera
	end)
	local active={}
	local function finish(part,success)
		local state=active[part]
		if not state then return end
		if state.success or state.ending and not success then return end
		pullBack(state)
		state.ending=os.clock()
		state.success=success
		amplitude=0
	end
	local function start(part,duration,deadline)
		if not part then return end
		local previous=active[part]
		if previous then
			pullBack(previous)
			if previous.surface then
				idle(previous.surface,pads[part] and pads[part].lit)
				previous.surface.cap.Color=previous.surface.home
			end
		end
		local now=os.clock()
		local age=math.clamp(workspace:GetServerTimeNow()-deadline+duration,0,0.12)
		for other,state in pairs(active) do
			if other~=part and not state.ending then finish(other,false) end
		end
		active[part]={began=now-age,duration=duration,count=0}
	end
	local function smooth(t)
		t=math.clamp(t,0,1)
		return t*t*(3-2*t)
	end
	local function advanceEffects(now)
		for part,state in pairs(active) do
			local info=pads[part]
			local surface=info and info.surface
			local elapsed=now-state.began
			if not state.ending then
				if standing==part and info and player:GetAttribute("EconomyReady") then
					state.left=nil
					if not state.started and elapsed>=0.08 then
						state.started=true
						focus(state,info.pad.lane,now)
						if info.tween then info.tween:Cancel() info.tween=nil end
					end
				else
					state.left=state.left or now
					if now-state.left>=0.055 then finish(part,false) end
				end
				if elapsed>state.duration+0.45 then finish(part,false) end
			end
			local tail=state.ending and now-state.ending or 0
			local span=state.success and 0.42 or 0.19
			if not info or not part.Parent or tail>=span or elapsed>state.duration+2 then
				pullBack(state)
				if surface and surface.arcs and surface.cap.Parent then
					idle(surface,info.lit)
					surface.cap.Color=surface.home
				end
				active[part]=nil
			elseif surface and surface.arcs then
				state.surface=surface
				local low=surface.low or surface.dim
				local bright=accents[info.pad.award] or white
				local gem=highlights[info.pad.award] or white
				local fade=state.ending and smooth((tail-(state.success and 0.16 or 0))/(span-(state.success and 0.16 or 0))) or 0
				if state.started then
					local depth=smooth((elapsed-0.08)/0.18)*(1-fade)
					surface.cap.Color=surface.home:Lerp(paletteOff,depth*(surface.solar and 0.42 or 0.32))
				end
				for i=1,4 do
					local age=elapsed-state.duration*(0.14+0.20*(i-1))
					if age>=0 and state.started and not state.left and not state.ending and state.count<i then
						state.count=i
						if age<state.duration*0.2 then
							play(lineSound,levels[i],pitches[i])
							shakeTime,amplitude=now,impulses[i]
						end
					end
					if state.success or i<=state.count then
						local color=white:Lerp(bright,smooth(age/0.105))
						local light=state.success and 1-fade or smooth(age/0.03)*(1-smooth((tail-(4-i)*0.025)/0.115))
						paint(surface.arcs[i],low:Lerp(color,light),light>0.18)
					end
					if state.success then
						paint(surface.gems[i],low:Lerp(gem,1-fade),fade<0.8)
					end
				end
			end
		end
	end
	player.CharacterRemoving:Connect(function()
		releaseZoom()
		for part in pairs(active) do finish(part,false) end
		amplitude=0
	end)
	script.Destroying:Connect(function()
		releaseZoom()
		run:UnbindFromRenderStep("RebirthClear62")
		run:UnbindFromRenderStep("RebirthShake62")
		restoreCamera()
		for _,sound in ipairs(voices) do sound:Destroy() end
	end)
	event.OnClientEvent:Connect(function(action,part,section,source,deadline)
		if action=="ArcStart" then
			if source and source==player.Character and deadline>workspace:GetServerTimeNow() then start(part,section,deadline) end
		elseif action=="ArcCancel" then
			if source==player.Character then finish(part,false) end
		elseif action=="MegaBought" then
			if not source or source~=player.Character then return end
			if part and not active[part] then start(part,0.1,workspace:GetServerTimeNow()) end
			finish(part,true)
			play(finalSound,1.1,1)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then pulse(root,section) end
			local info = part and pads[part]
			if info then
				info.untilTime = os.clock()+0.28
				local emitters = padEmitters(part,info)
				if emitters then
					for _,item in ipairs(emitters) do item:Emit(1) end
				end
			end
		elseif action == "Bought" and part and pads[part] then
			pads[part].untilTime = os.clock()+0.16
		end
	end)
	local nextScan, nextStyle, nextSample, since = 0, 0, 0, 0
	local previous, current, character
	local moving = {}

	local dwell=0.2
	local function contact()
		local target,origin,started,active
		return function(part,position,now)
			if not part or not position then
				target,origin,started,active=nil,nil,nil,nil
				return nil
			end
			if target~=part then
				target,origin,started,active=part,position,now,nil
			elseif not active then
				local x,z=position.X-origin.X,position.Z-origin.Z
				if x*x+z*z>0.16 then
					origin,started=position,now
				elseif now-started>=dwell then
					active=target
				end
			end
			return active
		end
	end
	local settle=contact()
	local focused
	local function ease(x)
		x=math.clamp(x,0,1)
		return x*x*(3-2*x)
	end
	local function advanceRows(info,active,dt)
		local phase=info.phase or 0
		if (active and phase==1) or (not active and phase==0) then return phase end
		local step=math.min(dt,0.05)
		phase=math.clamp(phase+(active and step/0.235 or -step/0.27),0,1)
		info.phase=phase
		return phase
	end
	local function paintRows(info,opacity)
		local base=info.baseLabel
		if not base then return end
		local phase=info.phase or 0
		if info.drawnPhase~=phase then
			info.drawnPhase=phase
			local price=info.priceLabel
			if price then
				local lift=ease((phase-0.23)/0.77)
				price.Position=UDim2.fromScale(0.03,0.68-0.278*lift)
			end
		end
		local alpha=opacity*(1-ease(phase/0.56))
		if alpha==info.drawnAlpha then return end
		info.drawnAlpha=alpha
		base.TextTransparency=1-alpha
		base.TextStrokeTransparency=1-0.82*alpha
	end

	local function updateView(button, info, camera, amount)
		local gui = info.gui
		if not gui or not gui.Parent then return end
		local distance = (camera.CFrame.Position-button.Position).Magnitude
		local point,visible = camera:WorldToViewportPoint(button.Position+info.base+Vector3.new(0,3*amount,0))
		if distance >= 140 or not visible then
			if gui.Enabled then gui.Enabled = false end
			return
		end
		if amount ~= info.last then
			info.last = amount
			gui.StudsOffset = info.base + Vector3.new(0,3*amount,0)
		end
		local t = math.clamp((distance-80)/60,0,1)
		local far = t*t*(3-2*t)
		local projected = gui.Size.Y.Scale*0.5*camera.ViewportSize.Y/(2*math.max(0.1,point.Z)*math.tan(math.rad(camera.FieldOfView)*0.5))
		if projected > 0 then
			local small = math.clamp((10-projected)/4,0,1)
			far = math.max(far,small*small*(3-2*small))
		end
		if far >= 1 then
			if gui.Enabled then gui.Enabled = false end
			return
		end
		local opacity=(1-far)*(1-0.45*amount)
		paintRows(info,opacity)
		motion.paint(info.view,1-opacity,math.clamp((distance-40)/90,0,1))
		if not gui.Enabled then gui.Enabled = true end
	end

	local function sample(now, char, data)
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local part = data and rules.support(char)
		standing = part and pads[part] and part or nil
		focused=settle(standing,root and root.Position,now)
		current = standing and pads[standing]
		if current and not rules.canUse(data, current.pad) then current = nil end
		if current ~= previous then since, previous = now, current end
		local earning = current and not current.pad.reset
		if earning then
			if not hum.IsPlaying then hum:Play() end
		elseif hum.IsPlaying then hum:Stop() end
		particles(root,earning and now-since >= dwell and current.pad.award or nil)
	end

	local scanPosition
	local function stylePads(position, now, data)
		if now >= nextScan or not scanPosition or (position-scanPosition).Magnitude>32 then
			scanPosition=position
			nextScan = now + 0.12
			for button, info in pairs(pads) do
				local offset=position-button.Position
				if offset:Dot(offset) < (nearby[button] and 32400 or 27225) then
					nearby[button] = info
				elseif nearby[button] then
					setEmitters(button,info,false)
					if info.tween then illuminate(button,info,info.lit,false) end
					if info.gui then info.gui.Enabled = false end
					nearby[button] = nil
				end
			end
		end
		refreshLights(data)
		for button, info in pairs(nearby) do
			local available=info.lit
			if info.costLabel and info.unlocked ~= available then
				info.unlocked = available
				info.costLabel.Text = available and "Unlocked" or info.costText
			end
			local on=available and (current==info or now<(info.untilTime or 0))
			setEmitters(button,info,on)
		end
	end

	run:BindToRenderStep("PrestigePadMotion", Enum.RenderPriority.Camera.Value+1, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then return end
		local now = os.clock()
		local char = player.Character
		local data = player:GetAttribute("EconomyReady") and player:FindFirstChild("PlayerData")
		if char ~= character then
			character = char
			standing, current, previous = nil, nil, nil
			focused=settle(nil,nil,now)
			nextSample = 0
			motion.player = motion.track()
		end
		if now >= nextSample then
			nextSample = now + 1/60
			sample(now, char, data)
		end
		if standing and not pads[standing] then
			standing,current=nil,nil
			focused=settle(nil,nil,now)
		end
		if focused then moving[focused]=true end
		local pressed = current ~= nil or standing and pads[standing] and now < (pads[standing].untilTime or 0)
		motion.advance(motion.player, pressed, dt)
		if pressed then
			moving[standing] = true
			nearby[standing] = pads[standing]
		end
		local position = camera.CFrame.Position
		if now >= nextStyle or data~=lastData or (scanPosition and (position-scanPosition).Magnitude>32) then
			nextStyle = now + 0.08
			stylePads(position, now, data)
			updateSigns(data,position)
		end
		advanceEffects(now)
		for button,info in pairs(nearby) do
			if not moving[button] then updateView(button,info,camera,0) end
		end
		for part in pairs(moving) do
			local info = pads[part]
			if info then
				local phase=advanceRows(info,part==focused,dt)
				local amount = motion.advance(info.track, part == standing and pressed, dt)
				pressSurface(part,info,amount)
				updateView(part,info,camera,amount)
				if phase==0 and amount == 0 and (part ~= standing or not pressed) then moving[part] = nil end
			else
				moving[part] = nil
			end
		end
	end)
end