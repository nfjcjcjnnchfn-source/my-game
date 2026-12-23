return function(rootGui)
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local lighting = game:GetService("Lighting")

	local applied
	local remote = replicatedStorage:WaitForChild("ChangeSkyEvent")
	local skyFolder = replicatedStorage:WaitForChild("Sky")

	local function apply(skyName)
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
	end
	local player=game:GetService("Players").LocalPlayer
	local worlds=require(replicatedStorage:WaitForChild("PortalConfig")).Worlds
	local function sync()
		local id=player:GetAttribute("CurrentWorld")
		for _,world in ipairs(worlds) do
			if world.id==id then
				apply(world.skyName or (world==worlds[1] and "MainSky" or world.id.."Sky"))
				return
			end
		end
	end
	remote.OnClientEvent:Connect(apply)
	player:GetAttributeChangedSignal("CurrentWorld"):Connect(sync)
	sync()
end