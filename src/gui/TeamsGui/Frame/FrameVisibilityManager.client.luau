local frame = script.Parent
local StarterGui = game:GetService("StarterGui")

local function getScreenGui()
	local p = frame.Parent
	while p and not p:IsA("ScreenGui") do
		p = p.Parent
	end
	return p
end

local function toggleOtherGuis(enabled)
	local player = game.Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local myGui = getScreenGui()

	for _, gui in pairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui ~= myGui then
			gui.Enabled = enabled
		end
	end
end

-- 🔥 ПРАВИЛЬНЫЙ ФИКС ИНВЕНТАРЯ
local function setBackpackVisible(state)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, state)
end

local function update()
	if frame.Visible then
		toggleOtherGuis(false)
		setBackpackVisible(false)
	else
		toggleOtherGuis(true)
		setBackpackVisible(true)
	end
end

frame:GetPropertyChangedSignal("Visible"):Connect(update)

if frame.Visible then
	update()
end