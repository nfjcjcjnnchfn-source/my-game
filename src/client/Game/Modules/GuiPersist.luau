local Players = game:GetService("Players")

local GuiPersist = {}

GuiPersist.RestartOnSpawn = false

local LocalPlayer = Players.LocalPlayer
local Connections = {}

local function apply(item)
	if not item or not item:IsA("ScreenGui") then
		return
	end

	if item.ResetOnSpawn == false then
		return
	end

	pcall(function()
		item.ResetOnSpawn = false
	end)
end

function GuiPersist.Init()
	GuiPersist.Stop()

	local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end

	for _, item in playerGui:GetChildren() do
		apply(item)
	end

	table.insert(Connections, playerGui.ChildAdded:Connect(function(item)
		apply(item)
		task.defer(apply, item)
	end))
end

function GuiPersist.Stop()
	for _, connection in ipairs(Connections) do
		if connection.Connected then
			connection:Disconnect()
		end
	end

	table.clear(Connections)
end

return GuiPersist