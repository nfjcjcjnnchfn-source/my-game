local replicatedStorage = game:GetService("ReplicatedStorage")

local icon = require(replicatedStorage:WaitForChild("Icon"))

local modes = table.freeze({
	{
		key = "economy",
		title = "Economy Mode",
		order = 1,
		wip = true,
	},
	{
		key = "technology",
		title = "Technology Mode",
		order = 2,
		wip = true,
	},
})

local states = {}
local buttons = {}

local function labelFor(mode)
	local state = states[mode.key] and "ON" or "OFF"
	local suffix = mode.wip and " [WIP]" or ""
	return string.format("%s: %s%s", mode.title, state, suffix)
end

local function refresh(mode)
	local button = buttons[mode.key]
	if button then
		button:setLabel(labelFor(mode))
	end
end

local function toggle(mode)
	if mode.wip then
		return
	end
	states[mode.key] = not states[mode.key]
	refresh(mode)
	if mode.onChanged then
		task.spawn(mode.onChanged, states[mode.key])
	end
end

for _, mode in ipairs(modes) do
	states[mode.key] = false

	local button = icon.new()
	button:setOrder(mode.order)
	button:oneClick()
	buttons[mode.key] = button

	refresh(mode)

	button.selected:Connect(function()
		toggle(mode)
	end)
end