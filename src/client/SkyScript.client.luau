local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local remote = ReplicatedStorage:WaitForChild("ChangeSkyEvent")
local skyFolder = ReplicatedStorage:WaitForChild("Sky")

remote.OnClientEvent:Connect(function(skyName)
	local template = skyFolder:FindFirstChild(skyName)
	if not template then
		warn("Sky не найден в папке Sky: " .. tostring(skyName))
		return
	end

	-- убираем текущее небо локально
	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("Sky") then
			obj:Destroy()
		end
	end

	-- ставим нужное небо
	template:Clone().Parent = Lighting
end)