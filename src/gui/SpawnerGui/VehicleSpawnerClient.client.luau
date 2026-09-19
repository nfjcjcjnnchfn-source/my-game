local replicatedstorage = game:GetService("ReplicatedStorage")
local tweenservice = game:GetService("TweenService")
local runservice = game:GetService("RunService")
local contentprovider = game:GetService("ContentProvider")

local gui = script.Parent

local root = gui:WaitForChild("Root")
local window = root:WaitForChild("Window")
local main = window:WaitForChild("MainFrame")
local list = main:WaitForChild("VehicleList")
local closebutton = window:WaitForChild("CloseButton")
local searchbar = window:WaitForChild("SearchBar")
local searchbox = searchbar:WaitForChild("SearchBox")

local icon = require(replicatedstorage:WaitForChild("Icon"))
local spawnremote = replicatedstorage:WaitForChild("SpawnCar")
local deleteremote = replicatedstorage:WaitForChild("DeleteCars")
local viewmodels = replicatedstorage:WaitForChild("SpawnerViewportModels")
local spawndata = replicatedstorage:FindFirstChild("VehicleSpawnerData")

local placeholder = "rbxassetid://75350109522693"
local startangle = 0
local pitchangle = 0
local rollangle = 0
local spinspeed = 48
local hoverdelay = 1.5
local returntime = 1
local preloadcount = 6
local idleclear = 18
local framestep = 1 / 60
local renderbudget = 0

gui:SetAttribute("ImagePlaceholder", placeholder)
gui:SetAttribute("RenderMode", "Viewport")
gui:SetAttribute("RotateOnHover", true)
gui:SetAttribute("StartAngle", startangle)

local closeevent = gui:FindFirstChild("CloseFromSpawner")
if not closeevent then
	closeevent = Instance.new("BindableEvent")
	closeevent.Name = "CloseFromSpawner"
	closeevent.Parent = gui
end

local cards = {}
local active = {}
local linked = {}
local loaded = {}
local states = {}
local busy = false
local dirty = false
local warming = false

local fadeinfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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

local function asset(text)
	text = tostring(text or "")
	text = string.gsub(text, "%s+", "")

	if text == "" or text == "0" or text == "rbxassetid://0" then
		return placeholder
	end

	if string.find(text, "rbxassetid://", 1, true) then
		return text
	end

	if tonumber(text) then
		return "rbxassetid://" .. text
	end

	return placeholder
end

local function numberid(value)
	if typeof(value) == "number" then
		return value
	end

	if typeof(value) == "string" and tonumber(value) then
		return tonumber(value)
	end

	return value
end

local function makename(text)
	text = tostring(text or "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	text = string.gsub(text, "'", "")
	text = string.gsub(text, "’", "")
	text = string.gsub(text, "%s+", "")
	text = string.gsub(text, "[^%w_]", "")

	if text == "" then
		text = "VehicleCard"
	end

	return text
end

local function ease(t)
	t = math.clamp(t, 0, 1)
	return 1 - math.pow(1 - t, 5)
end

local function deltaangle(a, b)
	return (b - a + 180) % 360 - 180
end

local function gettitle(button)
	local item = button:FindFirstChild("VehicleTitle")

	if item and item:IsA("TextLabel") then
		return item
	end

	local old = button:FindFirstChild("Header Title")
	if old and old:IsA("TextLabel") then
		old.Name = "VehicleTitle"
		return old
	end

	local best = nil

	for _, child in ipairs(button:GetChildren()) do
		if child:IsA("TextLabel") then
			if not best or child.TextSize > best.TextSize then
				best = child
			end
		end
	end

	if best then
		best.Name = "VehicleTitle"
	end

	return best
end

local function getimage(button)
	local item = button:FindFirstChild("VehicleImage")

	if item and item:IsA("ImageLabel") then
		return item
	end

	local old = button:FindFirstChild("Image")
	if old and old:IsA("ImageLabel") then
		old.Name = "VehicleImage"
		return old
	end

	for _, child in ipairs(button:GetChildren()) do
		if child:IsA("ImageLabel") and child.Name ~= "HoverOutline" then
			child.Name = "VehicleImage"
			return child
		end
	end

	return nil
end

local function getoutline(button)
	local item = button:FindFirstChild("HoverOutline")

	if item and item:IsA("ImageLabel") then
		return item
	end

	return nil
end

local function sethoverstate(button, active, instant)
	local image = getimage(button)
	local outline = getoutline(button)
	local imagetransparency = active and 1 or 0
	local outlinetransparency = active and 0 or 1

	if image then
		image.Visible = true

		if instant then
			image.ImageTransparency = imagetransparency
		else
			tweenservice:Create(image, fadeinfo, {
				ImageTransparency = imagetransparency,
			}):Play()
		end
	end

	if outline then
		outline.Visible = true

		if instant then
			outline.ImageTransparency = outlinetransparency
		else
			tweenservice:Create(outline, fadeinfo, {
				ImageTransparency = outlinetransparency,
			}):Play()
		end
	end
end

local function getsound(button, name, id, volume)
	local item = button:FindFirstChild(name)

	if item and item:IsA("Sound") then
		return item
	end

	item = Instance.new("Sound")
	item.Name = name
	item.SoundId = id
	item.Volume = volume
	item.Parent = button

	return item
end

local function getviewport(button)
	local viewport = button:FindFirstChild("VehicleViewport")

	if not viewport then
		viewport = Instance.new("ViewportFrame")
		viewport.Name = "VehicleViewport"
		viewport.Parent = button
	end

	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position = UDim2.fromScale(0.5, 0.47)
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.ImageTransparency = 0
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(-0.35, -1, -0.45)
	viewport.Ambient = Color3.fromRGB(135, 135, 135)
	viewport.ZIndex = math.max(button.ZIndex + 2, viewport.ZIndex)

	local world = viewport:FindFirstChild("VehicleWorld")
	if not world then
		world = Instance.new("WorldModel")
		world.Name = "VehicleWorld"
		world.Parent = viewport
	end

	local camera = viewport:FindFirstChild("VehicleCamera")
	if not camera then
		camera = Instance.new("Camera")
		camera.Name = "VehicleCamera"
		camera.Parent = viewport
	end

	viewport.CurrentCamera = camera

	return viewport, world, camera
end

local function setvisibleimage(button, enabled)
	local image = getimage(button)
	if not image then
		return
	end

	image.Visible = true
	image.ImageTransparency = enabled and 0 or 1
	image.BackgroundTransparency = 1
	image.ImageColor3 = Color3.fromRGB(255, 255, 255)
end

local function preparelayers(button)
	local img = getimage(button)
	local viewport = getviewport(button)
	local label = gettitle(button)
	local line = getoutline(button)

	if img then
		img.Image = asset(img.Image)
		img.Visible = true
		img.ImageTransparency = 0
		img.BackgroundTransparency = 1
		img.ImageColor3 = Color3.fromRGB(255, 255, 255)
		img.ScaleType = Enum.ScaleType.Crop
		img.ZIndex = button.ZIndex + 1
	end

	if viewport then
		viewport.Visible = false
		viewport.ZIndex = math.max(button.ZIndex + 2, viewport.ZIndex)
	end

	if label then
		label.Visible = true
		label.TextTransparency = 0
		label.ZIndex = math.max(button.ZIndex + 6, label.ZIndex)
	end

	if line then
		line.Visible = true
		line.ImageTransparency = 1
		line.ZIndex = math.max(button.ZIndex + 7, line.ZIndex)
	end
end

local function clearworld(world)
	for _, item in ipairs(world:GetChildren()) do
		item:Destroy()
	end
end

local function sanitize(model)
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.CastShadow = false
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
end

local function fitcamera(model, camera)
	local cf, size = model:GetBoundingBox()
	local biggest = math.max(size.X, size.Y, size.Z, 1)
	local focus = cf.Position
	local distance = biggest * 1.35
	local height = math.max(size.Y * 0.22, biggest * 0.1)
	local angle = math.rad(32)

	local pos = focus + Vector3.new(
		math.sin(angle) * distance,
		height,
		math.cos(angle) * distance
	)

	camera.FieldOfView = 31
	camera.CFrame = CFrame.lookAt(pos, focus + Vector3.new(0, height * 0.12, 0))
end

local function modelbyid(id, name)
	for _, model in ipairs(viewmodels:GetChildren()) do
		if model:IsA("Model") then
			local modelid = model:GetAttribute("VehicleId")

			if modelid == id or tostring(modelid) == tostring(id) then
				return model
			end

			if model.Name == name then
				return model
			end
		end
	end

	return nil
end

local function state(button)
	local item = states[button]

	if not item then
		item = {
			angle = startangle,
			start = startangle,
			hovering = false,
			returning = false,
			returnfrom = startangle,
			returnstarted = 0,
			leavestamp = 0,
			lasttouch = 0,
			model = nil,
			base = CFrame.Angles(math.rad(pitchangle), 0, math.rad(rollangle)),
		}

		states[button] = item
	end

	return item
end

local function pivot(button, angle)
	local item = state(button)
	item.angle = angle % 360

	if item.model and item.model.Parent then
		item.model:PivotTo(item.base * CFrame.Angles(0, math.rad(item.angle), 0))
	end
end

local function loadviewport(button)
	if loaded[button] then
		local item = state(button)
		item.lasttouch = os.clock()
		return
	end

	local id = button:GetAttribute("VehicleId")
	local name = button:GetAttribute("VehicleName")
	local source = modelbyid(id, name)

	if not source then
		return
	end

	loaded[button] = true

	local viewport, world, camera = getviewport(button)
	clearworld(world)

	local model = source:Clone()
	model.Name = "VehicleModel"
	sanitize(model)
	model.Parent = world

	local cf = model:GetBoundingBox()
	model:PivotTo(CFrame.new(Vector3.zero) * CFrame.fromMatrix(Vector3.zero, cf.RightVector, cf.UpVector, cf.LookVector))

	fitcamera(model, camera)

	local offset = tonumber(button:GetAttribute("PreviewYawOffset")) or tonumber(source:GetAttribute("PreviewYawOffset")) or 0
	local target = (startangle + offset) % 360
	local item = state(button)

	item.model = model
	item.start = target
	item.angle = target
	item.returning = false
	item.lasttouch = os.clock()

	pivot(button, target)

	viewport.Visible = true
	setvisibleimage(button, not item.hovering)

	pcall(function()
		contentprovider:PreloadAsync({model})
	end)
end

local function release(button)
	local viewport = button:FindFirstChild("VehicleViewport")

	if viewport then
		local world = viewport:FindFirstChild("VehicleWorld")
		if world then
			clearworld(world)
		end

		viewport.Visible = false
	end

	local item = states[button]
	if item then
		item.model = nil
		item.hovering = false
		item.returning = false
		item.angle = item.start or startangle
		item.lasttouch = 0
	end

	loaded[button] = nil
	sethoverstate(button, false, true)
	setvisibleimage(button, true)
end

local function cleanup()
	local now = os.clock()

	for button, item in pairs(states) do
		if loaded[button] and not item.hovering and not item.returning then
			if not button.Parent or not button.Visible or not root.Visible or now - item.lasttouch > idleclear then
				release(button)
			end
		end
	end
end

local function fallback(button, source)
	local img = getimage(button)
	if not img then
		return
	end

	local id = asset(source)

	img.Image = id
	img.Visible = true
	img.ImageTransparency = 0
	img.BackgroundTransparency = 1
	img.ImageColor3 = Color3.fromRGB(255, 255, 255)
end

local function frameorder()
	local order = 10

	for _, row in ipairs(list:GetChildren()) do
		if row:IsA("Frame") then
			if row.Name == "ListHeader" or row.Name == "1 - Header" then
				row.Name = "ListHeader"
				row.Visible = true
				row.LayoutOrder = 0
			elseif row.Name == "ListFooter" or row.Name == "3 - Footer" then
				row.Name = "ListFooter"
				row.Visible = true
				row.LayoutOrder = 999999
			elseif row.Name == "VehicleRow" or row.Name == "2- Main Stuff" then
				row.Name = "VehicleRow"
				row.Visible = true
				row.LayoutOrder = order
				order += 1
			end
		end
	end
end

local function collect()
	table.clear(cards)
	frameorder()

	for _, button in ipairs(list:GetDescendants()) do
		if button:IsA("TextButton") then
			local ok = button:GetAttribute("IsVehicleCard") == true
				or button.Name == "Spawner Button"
				or button.Name == "VehicleCard"
				or string.match(button.Name, "^VehicleCard%d+$") ~= nil

			if ok then
				button.Text = ""
				button.Visible = false
				button.AutoButtonColor = false
				button.Active = true
				button.Selectable = true
				button:SetAttribute("IsVehicleCard", true)
				button:SetAttribute("RenderMode", "Viewport")

				preparelayers(button)

				for _, child in ipairs(button:GetChildren()) do
					if child:IsA("LocalScript") then
						child.Enabled = false
					end
				end

				table.insert(cards, button)
			end
		end
	end

	table.sort(cards, function(a, b)
		local ai = a:GetAttribute("CardIndex")
		local bi = b:GetAttribute("CardIndex")

		if typeof(ai) == "number" and typeof(bi) == "number" then
			return ai < bi
		end

		return a:GetFullName() < b:GetFullName()
	end)
end

local function sources()
	local result = {}

	if spawndata and #spawndata:GetChildren() > 0 then
		for _, item in ipairs(spawndata:GetChildren()) do
			local name = item:GetAttribute("DisplayName")
			local id = numberid(item:GetAttribute("VehicleId"))
			local category = item:GetAttribute("VehicleCategory")
			local img = item:GetAttribute("VehicleImage")
			local offset = tonumber(item:GetAttribute("PreviewYawOffset")) or 0
			local search = item:GetAttribute("SearchText")

			if typeof(name) ~= "string" or name == "" then
				name = item.Name
			end

			if id == nil then
				continue
			end

			if typeof(category) ~= "string" or category == "" then
				category = "Default"
			end

			if typeof(search) ~= "string" or search == "" then
				search = clean(name .. " " .. tostring(id) .. " " .. category)
			end

			table.insert(result, {
				name = name,
				id = id,
				category = category,
				image = asset(img),
				offset = offset,
				search = search,
			})
		end
	else
		for _, model in ipairs(viewmodels:GetChildren()) do
			if model:IsA("Model") then
				local name = model:GetAttribute("DisplayName")
				local id = numberid(model:GetAttribute("VehicleId"))
				local category = model:GetAttribute("VehicleCategory") or model:GetAttribute("CarCategory")
				local img = model:GetAttribute("VehicleImage")
				local offset = tonumber(model:GetAttribute("PreviewYawOffset")) or 0

				if typeof(name) ~= "string" or name == "" then
					name = model.Name
				end

				if id == nil then
					continue
				end

				if typeof(category) ~= "string" or category == "" then
					category = "Default"
				end

				table.insert(result, {
					name = name,
					id = id,
					category = category,
					image = asset(img),
					offset = offset,
					search = clean(name .. " " .. tostring(id) .. " " .. category),
				})
			end
		end
	end

	table.sort(result, function(a, b)
		local ca = clean(a.category)
		local cb = clean(b.category)

		if ca == cb then
			return clean(a.name) < clean(b.name)
		end

		return ca < cb
	end)

	return result
end

local function denied()
	local label = window:FindFirstChild("AccessDenied", true)

	if not label or not label:IsA("TextLabel") then
		return
	end

	label.Visible = true
	label.BackgroundTransparency = 0
	label.TextTransparency = 0

	local tween = tweenservice:Create(
		label,
		TweenInfo.new(1.4, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
		{
			BackgroundTransparency = 1,
			TextTransparency = 1,
		}
	)

	tween:Play()
	tween.Completed:Once(function()
		label.Visible = false
	end)
end

local function spawnvehicle(button)
	if busy then
		return
	end

	local id = numberid(button:GetAttribute("VehicleId"))
	if id == nil then
		return
	end

	busy = true

	local ok, success, waittime = pcall(function()
		return spawnremote:InvokeServer(id)
	end)

	if ok and success == true then
		root.Visible = false
		closeevent:Fire()

		local delaytime = tonumber(waittime) or 0

		if delaytime > 0 then
			task.delay(delaytime, function()
				busy = false
			end)
		else
			busy = false
		end
	else
		busy = false
		denied()
	end
end

local function beginhover(button)
	local item = state(button)

	item.hovering = true
	item.returning = false
	item.leavestamp += 1
	item.lasttouch = os.clock()

	loadviewport(button)
end

local function endhover(button)
	local item = state(button)

	item.hovering = false
	item.leavestamp += 1
	item.lasttouch = os.clock()

	local stamp = item.leavestamp

	task.delay(hoverdelay, function()
		local current = states[button]

		if not current or current.hovering or current.leavestamp ~= stamp or not current.model then
			return
		end

		current.returning = true
		current.returnfrom = current.angle
		current.returnstarted = os.clock()
		current.lasttouch = os.clock()
	end)
end

local function bind(button)
	if linked[button] then
		return
	end

	linked[button] = true

	local hover = getsound(button, "HoverSound", "rbxassetid://138744734909383", 0.35)
	local click = getsound(button, "ClickSound", "rbxassetid://542332175", 0.45)

	sethoverstate(button, false, true)

	button.MouseEnter:Connect(function()
		beginhover(button)
		sethoverstate(button, true, false)
		hover:Play()
	end)

	button.MouseLeave:Connect(function()
		sethoverstate(button, false, false)
		endhover(button)
	end)

	button.MouseButton1Click:Connect(function()
		click:Play()
		spawnvehicle(button)
	end)

	button.Activated:Connect(function()
		click:Play()
		spawnvehicle(button)
	end)
end

local function apply(button, item, index)
	button.Name = makename(item.name)
	button.Text = ""
	button.Visible = true
	button.Active = true
	button.Selectable = true
	button.AutoButtonColor = false
	button.LayoutOrder = index

	button:SetAttribute("VehicleName", item.name)
	button:SetAttribute("VehicleId", item.id)
	button:SetAttribute("VehicleCategory", item.category)
	button:SetAttribute("VehicleImage", item.image)
	button:SetAttribute("PreviewYawOffset", item.offset or 0)
	button:SetAttribute("SearchText", item.search)

	local label = gettitle(button)
	if label then
		label.Text = item.name
		label.Visible = true
		label.TextTransparency = 0
	end

	fallback(button, item.image)

	local viewport = button:FindFirstChild("VehicleViewport")
	if viewport then
		viewport.Visible = false
	end

	sethoverstate(button, false, true)

	local itemstate = state(button)
	local target = (startangle + (item.offset or 0)) % 360

	itemstate.start = target
	itemstate.angle = target
	itemstate.hovering = false
	itemstate.returning = false
	itemstate.returnfrom = target
	itemstate.returnstarted = 0
	itemstate.leavestamp = 0
	itemstate.lasttouch = os.clock()

	bind(button)
	table.insert(active, button)
end

local function warm()
	if warming then
		return
	end

	warming = true

	task.defer(function()
		local count = 0
		local cap = tonumber(gui:GetAttribute("PreloadViewportCount")) or preloadcount

		for _, button in ipairs(active) do
			if count >= cap then
				break
			end

			if button.Visible and root.Visible then
				count += 1
				loadviewport(button)
				task.wait()
			end
		end

		warming = false
	end)
end

local function filter()
	local query = clean(searchbox.Text)

	for _, button in ipairs(active) do
		local text = button:GetAttribute("SearchText")
		if typeof(text) ~= "string" then
			text = ""
		end

		local visible = query == "" or string.find(text, query, 1, true) ~= nil
		button.Visible = visible

		local item = states[button]
		if item and not visible then
			item.hovering = false
			item.returning = false
			sethoverstate(button, false, true)
		end
	end

	frameorder()
	dirty = true

	if root.Visible then
		warm()
	end
end

local function build()
	collect()
	table.clear(active)

	for _, button in ipairs(cards) do
		button.Visible = false
		release(button)
	end

	local items = sources()

	for index, item in ipairs(items) do
		local button = cards[index]

		if button then
			apply(button, item, index)
		end
	end

	filter()
end

local function close()
	root.Visible = false
	closeevent:Fire()
end

local function topbar()
	local spawnericon = icon.getIcon("SpawnerGuiToggle") or icon.new()

	spawnericon
		:setName("SpawnerGuiToggle")
		:setImage("97945995784251")
		:align("Left")
		:setOrder(6)
		:setImageScale(0.75)
		:autoDeselect(false)
		:bindToggleItem(root)

	closeevent.Event:Connect(function()
		spawnericon:deselect()
		root.Visible = false
	end)

	local deleteicon = icon.getIcon("SpawnerGuiDelete") or icon.new()

	deleteicon
		:setName("SpawnerGuiDelete")
		:setImage("rbxassetid://9912835297")
		:setImageScale(0.75)
		:setOrder(7)
		:modifyTheme({
			{"IconButton", "BackgroundColor3", Color3.fromRGB(255, 255, 255)},
			{"IconGradient", "Color", ColorSequence.new(Color3.fromRGB(176, 0, 0), Color3.fromRGB(100, 0, 0))},
			{"IconGradient", "Enabled", true},
		})

	deleteicon:bindEvent("deselected", function()
		deleteremote:FireServer()
	end)

	deleteicon:oneClick()
end

runservice.RenderStepped:Connect(function(dt)
	renderbudget += dt

	if renderbudget < framestep then
		return
	end

	local step = renderbudget
	renderbudget = 0

	for button, item in pairs(states) do
		if item.model and item.model.Parent and button.Parent and button.Visible then
			if item.hovering then
				item.angle = (item.angle + spinspeed * step) % 360
				item.lasttouch = os.clock()
				item.model:PivotTo(item.base * CFrame.Angles(0, math.rad(item.angle), 0))
			elseif item.returning then
				local target = item.start or startangle
				local passed = os.clock() - item.returnstarted
				local alpha = math.clamp(passed / returntime, 0, 1)
				local eased = ease(alpha)
				local diff = deltaangle(item.returnfrom, target)

				item.angle = (item.returnfrom + diff * eased) % 360
				item.lasttouch = os.clock()
				item.model:PivotTo(item.base * CFrame.Angles(0, math.rad(item.angle), 0))

				if alpha >= 1 then
					item.angle = target
					item.returning = false
					item.model:PivotTo(item.base * CFrame.Angles(0, math.rad(target), 0))
				end
			end
		end
	end

	if dirty then
		dirty = false
		task.defer(cleanup)
	end
end)

searchbox:GetPropertyChangedSignal("Text"):Connect(filter)

closebutton.MouseButton1Click:Connect(close)
closebutton.Activated:Connect(close)

if spawndata then
	spawndata.ChildAdded:Connect(function()
		task.defer(build)
	end)

	spawndata.ChildRemoved:Connect(function()
		task.defer(build)
	end)
end

viewmodels.ChildAdded:Connect(function()
	task.defer(build)
end)

viewmodels.ChildRemoved:Connect(function()
	task.defer(build)
end)

root:GetPropertyChangedSignal("Visible"):Connect(function()
	if root.Visible then
		task.defer(warm)
	else
		for button, item in pairs(states) do
			item.hovering = false
			item.returning = false
			sethoverstate(button, false, true)
		end

		dirty = true
	end
end)

gui.Enabled = true
root.Visible = false

topbar()
build()