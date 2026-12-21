return function(rootGui)
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local lighting = game:GetService("Lighting")

	local applied
	local remote = replicatedStorage:WaitForChild("ChangeSkyEvent")
	local skyFolder = replicatedStorage:WaitForChild("Sky")

	remote.OnClientEvent:Connect(function(skyName)
		if applied and applied.Parent==lighting and applied.Name==skyName then return end
		local template = skyFolder:FindFirstChild(skyName)
		if not template then
			warn("Sky не найден в папке Sky: " .. tostring(skyName))
			return
		end

		for _, obj in ipairs(lighting:GetChildren()) do
			if obj:IsA("Sky") then
				obj:Destroy()
			end
		end

		applied=template:Clone()
		applied.Parent=lighting
	end)
end