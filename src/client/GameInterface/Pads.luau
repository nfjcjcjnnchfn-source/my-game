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
	local hum = sound("14810387808", true)
	local success = sound("80736831159506", false)
	local pads, nearby = {}, {}
	local decimal = require(shared:WaitForChild("AscensionDecimal"))
	local balance = require(shared:WaitForChild("AscensionBalance"))
	local values = {}
	local signKeys = {"Prestige","MegaPrestige","SuperPrestige","UltraPrestige"}
	local previousPass,revision,factors = 0,0
	local function updateSigns(data,position)
		if not data then return end
		local pass = balance.pass(player)
		local dirty = pass ~= previousPass or not factors
		for _,key in ipairs(signKeys) do
			local stat = data:FindFirstChild(key)
			local value = stat and stat:GetAttribute("Exact")
			if not value then return end
			if key == "Prestige" or key == "MegaPrestige" then value = value == "0" and "0" or "1" end
			if values[key] ~= value then values[key] = value dirty = true end
		end
		if dirty then
			factors = balance.boosts(values,pass)
			previousPass = pass
			revision = revision+1
		end
		for button,info in pairs(nearby) do
			if info.gainLabel and info.revision ~= revision then
				local amount = balance.reward(info.pad,factors)
				if amount then
					info.revision = revision
					info.gainLabel.Text = "+"..decimal.format(decimal.number(amount)).." "..info.title
				end
			end

		end
	end
	local function register(part)
		local pad = rules.read(part)
		if not pad then
			local previous = pads[part]
			if previous and previous.gui then previous.gui.Enabled = false end
			pads[part],nearby[part] = nil,nil
			return
		end
		local previous = pads[part]
		local gui = part:FindFirstChildWhichIsA("BillboardGui")
		local info = {pad = pad, gui = gui, track = previous and previous.track or motion.track()}
		if previous then
			info.on,info.emitters,info.socket = previous.on,previous.emitters,previous.socket
			info.untilTime = previous.untilTime
			if previous.tween then previous.tween:Cancel() end
		end
		info.color = previous and previous.color or part.Color
		info.material = previous and previous.material or (part.Material == Enum.Material.Neon and Enum.Material.SmoothPlastic or part.Material)
		if gui then
			info.base = previous and previous.gui == gui and previous.base or gui.StudsOffset
			gui.MaxDistance = 140
			if not previous or gui ~= previous.gui then gui.Enabled = false end
			for _,label in ipairs(gui:GetDescendants()) do
				if label:IsA("TextLabel") then
					if label.Text:match("^%s*%+") then
						info.gainLabel = label
						info.title = pad.award:gsub("(%l)(%u)","%1 %2")
					elseif pad.lane == 1 and pad.index > 1 then
						info.costLabel = label
						info.costText = "(Requires "..part.Requires.Value.." Cash)"
					end
				end
			end
			info.view = motion.capture(gui)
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
		if item.Name ~= "Button" and not item:IsA("ValueBase") and not item:IsA("BillboardGui") and not item:IsA("TextLabel") and not item:IsA("UIStroke") and not item:IsA("UIGradient") then return end
		local part = item:IsA("BasePart") and item or item:FindFirstAncestorWhichIsA("BasePart")
		if not part or part.Name ~= "Button" or queued[part] then return end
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
		if item:IsA("ParticleEmitter") and item.Name == "Main" then
			local button = item:FindFirstAncestorWhichIsA("BasePart")
			local info = button and pads[button]
			if info then info.socket,info.emitters,info.on = nil,nil,nil end
		elseif pads[item] then
			if pads[item].tween then pads[item].tween:Cancel() end
			pads[item],nearby[item] = nil,nil
		end
	end)
	local group = workspace:FindFirstChild("Buttons")
	local scope = group and group:FindFirstChild("Pads") or workspace
	for _, item in ipairs(scope:GetDescendants()) do
		if item.Name == "Button" and item:IsA("BasePart") then register(item) end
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
	local function release()
		if attachment then attachment:Destroy() end
		attachment,activeColor,occupiedUntil = nil,nil,0
		table.clear(pool)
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
			if name then tint(emitter,name) end
			emitter.Enabled = name ~= nil
		end
		activeColor = name
	end
	local function pulse(root,name)
		if not colors[name] or not prepare(root) then return end
		activeColor = nil
		occupiedUntil = os.clock()+0.36
		for _,emitter in ipairs(pool) do
			emitter.Enabled = false
			emitter:Clear()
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
					item.Lifetime = NumberRange.new(0.38,0.54)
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
	event.OnClientEvent:Connect(function(action,part,section,source)
		if action == "MegaBought" then
			if source and source ~= player.Character then return end
			success:Play()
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
	local previous, current, standing, character
	local moving = {}
	local run = game:GetService("RunService")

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
		motion.paint(info.view,1-(1-far)*(1-0.45*amount),math.clamp((distance-40)/90,0,1))
		if not gui.Enabled then gui.Enabled = true end
	end

	local function sample(now, char, data)
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local part = data and rules.support(char)
		standing = part and pads[part] and part or nil
		current = standing and pads[standing]
		if current and not rules.canUse(data, current.pad) then current = nil end
		if current ~= previous then since, previous = now, current end
		local earning = current and not current.pad.reset
		if earning then
			if not hum.IsPlaying then hum:Play() end
		elseif hum.IsPlaying then hum:Stop() end
		particles(root,earning and now-since >= 0.2 and current.pad.award or nil)
	end

	local function stylePads(position, now, data)
		if now >= nextScan then
			nextScan = now + 0.12
			for button, info in pairs(pads) do
				if (position-button.Position).Magnitude < 175 then
					nearby[button] = info
				elseif nearby[button] then
					setEmitters(button, nearby[button], false)
					if info.gui then info.gui.Enabled = false end
					nearby[button] = nil
				end
			end
		end
		for button, info in pairs(nearby) do
			local available = rules.canUse(data, info.pad) == true
			if info.costLabel and info.unlocked ~= available then
				info.unlocked = available
				info.costLabel.Text = available and "Unlocked" or info.costText
			end
			local on = current == info or now < (info.untilTime or 0)
			if info.pad.lane == 1 and not available then on = false end
			setEmitters(button, info, on)
			local material = (on or available) and Enum.Material.Neon or info.material
			if button.Material ~= material then button.Material = material end
			local enabled = material == Enum.Material.Neon
			if enabled ~= info.lit then
				info.lit = enabled
				if info.tween then info.tween:Cancel() end
				local color = info.color
				info.tween = game:GetService("TweenService"):Create(button,TweenInfo.new(0.38,Enum.EasingStyle.Sine),{Color=enabled and color or color:Lerp(Color3.fromRGB(55,60,78),0.38)})
				info.tween:Play()
			end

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
			nextSample = 0
			motion.player = motion.track()
		end
		if now >= nextSample then
			nextSample = now + 1/60
			sample(now, char, data)
		end
		if standing and not pads[standing] then standing,current = nil,nil end
		local pressed = current ~= nil or standing and pads[standing] and now < (pads[standing].untilTime or 0)
		motion.advance(motion.player, pressed, dt)
		if pressed then
			moving[standing] = true
			nearby[standing] = pads[standing]
		end
		local position = camera.CFrame.Position
		if now >= nextStyle then
			nextStyle = now + 0.08
			stylePads(position, now, data)
			updateSigns(data,position)
		end
		for button,info in pairs(nearby) do
			if not moving[button] then updateView(button,info,camera,0) end
		end
		for part in pairs(moving) do
			local info = pads[part]
			if info then
				local amount = motion.advance(info.track, part == standing and pressed, dt)
				updateView(part,info,camera,amount)
				if amount == 0 and (part ~= standing or not pressed) then moving[part] = nil end
			else
				moving[part] = nil
			end
		end
	end)
end