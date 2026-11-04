local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ReplicatedStorage:WaitForChild("UIModules")
local config = require(modules:WaitForChild("config"))
local panels = require(modules:WaitForChild("panels"))
local sky = require(modules:WaitForChild("sky"))
local borders = require(modules:WaitForChild("borders"))
local musicBridge = require(modules:WaitForChild("musicBridge"))
local hoverScaleButton = require(modules:WaitForChild("hoverScaleButton"))
local pulseButton = require(modules:WaitForChild("pulseButton"))

for name, frame in pairs(panels.frames) do
	local close = frame:FindFirstChild("Close", true)
	if close and close:IsA("TextButton") then
		hoverScaleButton.bind(close, {
			scale = config.closeHoverScale,
			duration = config.effectTime,
			anchor = Vector2.new(1, 0.5),
			grow = "x",
			onClick = function()
				panels.close(name)
			end,
		})
	end
end

local gsf = panels.frames.GSF

local skyButton = gsf:FindFirstChild("Sky", true)
if skyButton and skyButton:IsA("TextButton") then
	hoverScaleButton.bind(skyButton, {
		scale = config.skyHoverScale,
		duration = config.effectTime,
		anchor = Vector2.new(0.5, 0.5),
		grow = "uniform",
		onClick = function()
			panels.open("GSE")
		end,
	})
end

local bordersButton = gsf:FindFirstChild("Borders", true)
if bordersButton and bordersButton:IsA("TextButton") then
	hoverScaleButton.bind(bordersButton, {
		scale = config.skyHoverScale,
		duration = config.effectTime,
		anchor = Vector2.new(0.5, 0.5),
		grow = "uniform",
		onClick = function()
			panels.open("GBF")
		end,
	})
end

local musicButton = gsf:FindFirstChild("Music", true)
if musicButton and musicButton:IsA("TextButton") then
	local image = musicButton:FindFirstChildWhichIsA("ImageLabel")
	local label = musicButton:FindFirstChildWhichIsA("TextLabel")
	local originalImage = image and image.Image
	local muted = false
	hoverScaleButton.bind(musicButton, {
		scale = config.skyHoverScale,
		duration = config.effectTime,
		anchor = Vector2.new(0.5, 0.5),
		grow = "uniform",
		onClick = function()
			muted = not muted
			musicBridge.setMuted(muted)
			if image then
				image.Image = muted and config.musicMutedImage or originalImage
			end
			if label then
				label.Text = muted and "Unmute Music" or "Mute Music"
			end
		end,
	})
end

local gse = panels.frames.GSE
for _, frameName in ipairs({ "Day", "Sunrise", "Sunset" }) do
	local sub = gse:FindFirstChild(frameName)
	local applyButton = sub and sub:FindFirstChild("Apply", true)
	if applyButton and applyButton:IsA("TextButton") then
		hoverScaleButton.bind(applyButton, {
			scale = config.applyHoverScale,
			duration = config.applyTime,
			anchor = Vector2.new(0.5, 1),
			grow = "y",
			onClick = function()
				sky.apply(frameName)
			end,
		})
	end
end

local resetButton = gse:FindFirstChild("Reset", true)
if resetButton and resetButton:IsA("TextButton") then
	hoverScaleButton.bind(resetButton, {
		scale = config.resetHoverScale,
		duration = config.effectTime,
		anchor = Vector2.new(0.5, 0.5),
		grow = "uniform",
		onClick = function()
			sky.reset()
		end,
	})
end

local gbf = panels.frames.GBF
for _, child in ipairs(gbf:GetChildren()) do
	if child:IsA("TextButton") and borders.isBorder(child.Name) then
		local originalColor = child.BackgroundColor3
		pulseButton.bind(child, {
			onClick = function()
				local activeNow = borders.toggle(child.Name)
				child.BackgroundColor3 = activeNow and config.bordersActiveColor or originalColor
			end,
		})
	end
end