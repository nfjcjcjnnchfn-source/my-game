local Players = game:GetService("Players")
local player = Players.LocalPlayer

local cursor -- ссылка на твой кастомный курсор

-- 🔍 ищем cursor
local function findCursor()
	local playerGui = player:WaitForChild("PlayerGui")

	for _, gui in pairs(playerGui:GetDescendants()) do
		if gui.Name == "cursor" and (gui:IsA("ImageLabel") or gui:IsA("ImageButton")) then
			cursor = gui
			return
		end
	end
end

-- 🎒 есть ли Tool в руках
local function hasToolEquipped()
	local character = player.Character
	if not character then return false end

	for _, obj in pairs(character:GetChildren()) do
		if obj:IsA("Tool") then
			return true
		end
	end

	return false
end

-- 🔄 обновление курсора
local function updateCursor()
	if not cursor then return end

	if hasToolEquipped() then
		cursor.Visible = true
	else
		cursor.Visible = false
	end
end

-- 🧍 при появлении персонажа
local function onCharacterAdded(character)
	-- следим за инструментами
	character.ChildAdded:Connect(updateCursor)
	character.ChildRemoved:Connect(updateCursor)

	task.wait(0.1)
	updateCursor()
end

-- 🔁 если GUI обновился (например после смерти)
player.PlayerGui.DescendantAdded:Connect(function(obj)
	if obj.Name == "cursor" then
		findCursor()
		updateCursor()
	end
end)

-- запуск
findCursor()

if player.Character then
	onCharacterAdded(player.Character)
end

player.CharacterAdded:Connect(onCharacterAdded)