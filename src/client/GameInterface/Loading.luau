local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local active = false
local loading = {}
function loading.busy()
	return active
end
function loading.show(duration)
	local screen = gui:FindFirstChild("Loading")
	if active or not screen then return end
	active = true
	local image = screen:FindFirstChildWhichIsA("ImageLabel", true)
	local label = screen:FindFirstChildWhichIsA("TextLabel", true)
	local main = gui:FindFirstChild("Main")
	local restore = main and main.Enabled
	if main then main.Enabled = false end
	screen.Enabled = true
	local elapsed = 0
	local values = {}
	for _, item in ipairs(screen:GetDescendants()) do
		local function add(key) table.insert(values, {item, key, item[key]}) end
		if item:IsA("GuiObject") then add("BackgroundTransparency") end
		if item:IsA("ImageLabel") then add("ImageTransparency") end
		if item:IsA("TextLabel") then add("TextTransparency") end
		if item:IsA("UIStroke") then add("Transparency") end
	end
	local link
	link = game:GetService("RunService").RenderStepped:Connect(function(dt)
		elapsed = elapsed + dt
		if image then image.Rotation = (elapsed*288)%360 end
		if label then label.Text = "Loading" .. string.rep(".", math.floor(elapsed*4)%4) end
		if elapsed >= duration then
			link:Disconnect()
			screen.Enabled = false
			for _, entry in ipairs(values) do entry[1][entry[2]] = entry[3] end
			if main then main.Enabled = restore end
			active = false
		elseif elapsed > duration-0.3 then
			for _, entry in ipairs(values) do entry[1][entry[2]] = 1-(1-entry[3])*(duration-elapsed)/0.3 end
		end
	end)
end
return loading
