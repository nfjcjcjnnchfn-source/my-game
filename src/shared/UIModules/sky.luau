local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local config = require(script.Parent.config)

local sky = {}

local skyFolder = Lighting:FindFirstChild(config.skyFolderName)
	or ReplicatedStorage:FindFirstChild(config.skyFolderName)

local defaultSky
local current = Lighting:FindFirstChildOfClass("Sky")
if current then
	defaultSky = current:Clone()
elseif skyFolder then
	local saved = skyFolder:FindFirstChild(config.defaultSkyName)
	if saved and saved:IsA("Sky") then
		defaultSky = saved:Clone()
	end
end

local function clearSky()
	local existing = Lighting:FindFirstChildOfClass("Sky")
	if existing then
		existing:Destroy()
	end
end

function sky.apply(name)
	if not skyFolder then
		return
	end
	local template = skyFolder:FindFirstChild(name)
	if not template or not template:IsA("Sky") then
		return
	end
	clearSky()
	local clone = template:Clone()
	clone.Parent = Lighting
end

function sky.reset()
	clearSky()
	if defaultSky then
		local clone = defaultSky:Clone()
		clone.Parent = Lighting
	end
end

return sky