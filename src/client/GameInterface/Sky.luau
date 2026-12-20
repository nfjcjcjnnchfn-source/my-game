return function(rootGui)
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local lighting = game:GetService("Lighting")

	local remote = replicatedStorage:WaitForChild("ChangeSkyEvent")
	local skyFolder = replicatedStorage:WaitForChild("Sky")

	remote.OnClientEvent:Connect(function(skyName)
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

		template:Clone().Parent = lighting
	end)
end
