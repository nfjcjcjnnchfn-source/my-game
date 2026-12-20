return function()
	local motion = require(script.Parent:WaitForChild("BillboardMotion"))
	local shared = game:GetService("ReplicatedStorage")
	local player = game:GetService("Players").LocalPlayer
	local rules = require(shared:WaitForChild("PadRules"))
	local event = shared:WaitForChild("ButtonEvent")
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
	local function register(part)
		local pad = rules.read(part)
		if not pad then return end
		local previous = pads[part]
		local gui = part:FindFirstChildWhichIsA("BillboardGui")
		local info = {pad = pad, gui = gui, track = previous and previous.track or motion.track()}
		info.material = previous and previous.material or (part.Material == Enum.Material.Neon and Enum.Material.SmoothPlastic or part.Material)
		if gui then
			info.base = previous and previous.gui == gui and previous.base or gui.StudsOffset
			gui.MaxDistance = 300
			info.view = motion.capture(gui)
		end
		if nearby[part] then nearby[part] = info end
		pads[part] = info
	end
	local queued = {}
	local function changed(item)
		if item.Name ~= "Button" and not item:IsA("ValueBase") and not item:IsA("BillboardGui") and not item:IsA("TextLabel") and not item:IsA("UIStroke") then return end
		local part = item:IsA("BasePart") and item or item:FindFirstAncestorWhichIsA("BasePart")
		if not part or part.Name ~= "Button" or queued[part] then return end
		queued[part] = true
		task.defer(function()
			queued[part] = nil
			if part:IsDescendantOf(workspace) then register(part) end
		end)
	end
	workspace.DescendantAdded:Connect(changed)
	workspace.DescendantRemoving:Connect(function(item)
		if pads[item] then pads[item] = nil nearby[item] = nil end
	end)
	for _, item in ipairs(workspace:GetDescendants()) do
		if item.Name == "Button" then register(item) end
	end

	local colors = {
		Cash = Color3.fromRGB(99,188,99), Prestige = Color3.fromRGB(80,112,188),
		MegaPrestige = Color3.fromRGB(168,63,63), SuperPrestige = Color3.fromRGB(229,179,0),
		UltraPrestige = Color3.fromRGB(171,104,229)
	}
	local attachment, effect
	local function particles(root, name)
		if attachment and attachment.Parent ~= root then
			attachment:Destroy()
			attachment, effect = nil, nil
		end
		if not root or name == effect then return end
		if not attachment then
			local template = shared:FindFirstChild("G")
			if not template then return end
			attachment = template:Clone()
			attachment.Parent = root
		end
		effect = name
		for _, emitter in ipairs(attachment:GetDescendants()) do
			if emitter:IsA("ParticleEmitter") then
				local color = colors[name]
				if name == "UltraPrestige" and emitter.Name == "S" then color = Color3.fromRGB(230,89,139) end
				if color then emitter.Color = ColorSequence.new(color) end
				emitter.Enabled = color ~= nil
			end
		end
	end
	local burst, burstEnd = nil, 0
	event.OnClientEvent:Connect(function(action, part, section)
		if action == "MegaBought" then
			success:Play()
			burst, burstEnd = section, os.clock()+2
		end
		if part and pads[part] then pads[part].untilTime = os.clock()+0.3 end
	end)
	local function setEmitters(part, info, on)
		if info.on == on then return end
		info.on = on
		local socket = part:FindFirstChild("MainA")
		if socket then
			for _, item in ipairs(socket:GetChildren()) do
				if item:IsA("ParticleEmitter") and item.Name == "Main" then item.Enabled = on end
			end
		end
	end
	local nextScan, nextStyle, nextSample, since = 0, 0, 0, 0
	local previous, current, standing, character
	local moving = {}
	local run = game:GetService("RunService")

	local function updateView(button, info, position, amount)
		local gui = info.gui
		if not gui or not gui.Parent then return end
		if amount ~= info.last then
			info.last = amount
			gui.StudsOffset = info.base + Vector3.new(0, 3*amount, 0)
		end
		local distance = (position-button.Position).Magnitude
		local far = math.clamp((distance-80)/220, 0, 1)
		local weight = math.clamp((distance-40)/80, 0, 1)
		motion.paint(info.view, 1-(1-far)*(1-0.45*amount), weight)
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
		particles(root, now < burstEnd and burst or earning and now-since >= 1 and current.pad.award or nil)
	end

	local function stylePads(position, now, data)
		if now >= nextScan then
			nextScan = now + 0.2
			for button, info in pairs(pads) do
				if (position-button.Position).Magnitude < 320 then
					nearby[button] = info
				elseif nearby[button] then
					setEmitters(button, nearby[button], false)
					nearby[button] = nil
				end
			end
		end
		for button, info in pairs(nearby) do
			local on = current == info or now < (info.untilTime or 0)
			setEmitters(button, info, on)
			local material = (on or rules.canUse(data, info.pad)) and Enum.Material.Neon or info.material
			if button.Material ~= material then button.Material = material end
			if not moving[button] then updateView(button, info, position, 0) end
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
			burstEnd, nextSample = 0, 0
			motion.player = motion.track()
		end
		if now >= nextSample then
			nextSample = now + 1/60
			sample(now, char, data)
		end
		if standing and not pads[standing] then standing = nil end
		local pressed = standing ~= nil
		motion.advance(motion.player, pressed, dt)
		if pressed then
			moving[standing] = true
			nearby[standing] = pads[standing]
		end
		local position = camera.CFrame.Position
		if now >= nextStyle then
			nextStyle = now + 0.075
			stylePads(position, now, data)
		end
		for part in pairs(moving) do
			local info = pads[part]
			if info then
				local amount = motion.advance(info.track, part == standing, dt)
				updateView(part, info, position, amount)
				if amount == 0 and part ~= standing then moving[part] = nil end
			else
				moving[part] = nil
			end
		end
	end)
end
