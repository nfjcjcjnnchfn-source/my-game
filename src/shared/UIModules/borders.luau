local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local config = require(script.Parent.config)

local borders = {}

local folder = ReplicatedStorage:FindFirstChild(config.bordersFolderName)
local active = {}

function borders.isBorder(name)
	return folder ~= nil and folder:FindFirstChild(name) ~= nil
end

function borders.toggle(name)
	local existing = active[name]
	if existing then
		existing:Destroy()
		active[name] = nil
		return false
	end
	if not folder then
		return false
	end
	local template = folder:FindFirstChild(name)
	if not template then
		return false
	end
	local clone = template:Clone()
	clone.Parent = Workspace
	active[name] = clone
	return true
end

return borders