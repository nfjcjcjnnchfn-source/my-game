local main = {}

local config
local framework
local systemConfig
local player

local UI

-- || UI FUNCTIONS || --

local function displayNotification(title, description, duration, color)
	if not (UI and title and description and duration and color) then
		warn(`{script.Name} - Error displaying new Notification: Missing parameters`)
		return
	end

	local success, errorMsg = pcall(function()
		local finalColor = systemConfig.colors["info"]

		if typeof(color) == "string" then
			finalColor = systemConfig.colors[color] or finalColor
		elseif typeof(color) == "Color3" then
			finalColor = color
		else
			warn(`{script.Name} - Invalid color value provided, defaulting to info color`)
		end

		local notificationTemplate = UI.Interface.notifications.template.notification:Clone()
		notificationTemplate.color.BackgroundColor3 = finalColor
		notificationTemplate.description.Text = description
		notificationTemplate.title.Text = title
		notificationTemplate.Visible = true
		notificationTemplate.Parent = UI.Interface.notifications

		notificationTemplate:TweenSize(UDim2.new(1, 0, 0.268, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0.3, true)
		task.wait(duration)
		notificationTemplate:TweenSize(UDim2.new(0, 0, 0.268, 0), Enum.EasingDirection.In, Enum.EasingStyle.Linear, 0.3, true)
		task.wait(0.4)
		notificationTemplate:Destroy()
	end)

	if not success then
		warn(`{script.Name} - Error displaying notification: {errorMsg}`)
	end
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework, system, player, title, description, duration, color)
	framework = _framework
	config = require(system.Config)
	systemConfig = config.systemConfig
	
	player = player.LocalPlayer

	UI = framework.find(player.PlayerGui, script.Name, true)
	if not UI then return end

	displayNotification(title, description, duration, color)
end

function main.initiate()
end

return main