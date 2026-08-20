local Network = game.ReplicatedStorage:WaitForChild("Network")
local EquipClothing = Network:WaitForChild("EquipClothing")

EquipClothing.OnServerEvent:Connect(function(player, clothingFolderName)
	local character = player.Character
	if not character then return end

	-- Rimuovi vestiti esistenti
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Shirt") or item:IsA("Pants") then
			item:Destroy()
		end
	end

	local clothingFolder = Network.Storage:FindFirstChild("Clothing")
	if not clothingFolder then return end

	local clothing = clothingFolder:FindFirstChild(clothingFolderName)
	if clothing then
		for _, item in pairs(clothing:GetChildren()) do
			if item:IsA("Shirt") or item:IsA("Pants") then
				local newCloth = item:Clone()
				newCloth.Parent = character
			end
		end
	end
end)
