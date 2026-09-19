local datastoreService = game:GetService("DataStoreService")
local datastore = datastoreService:GetDataStore("Tools")

game.Players.PlayerAdded:Connect(function(player)
	local ownedTools = Instance.new("Folder")
	ownedTools.Parent = player
	ownedTools.Name = "OwnedTools"
	local data = datastore:GetAsync(player.UserId)
	if data then
		for _, i in data do
			local tool = Instance.new("StringValue", ownedTools)
			tool.Name = i
			game.ReplicatedStorage.OwnedTool:FireClient(player, i)
		end
	end
end)

game.Players.PlayerRemoving:Connect(function(player)
	local tab = {}
	local suc, err = pcall(function()
		for _, tool in pairs(player:WaitForChild("OwnedTools"):GetChildren()) do
			table.insert(tab, tool.Name)
		end
		if not datastore:GetAsync(player.UserId) then
			datastore:SetAsync(player.UserId, tab)
		else
			datastore:UpdateAsync(player.UserId, function(oldVal)
				return tab
			end)
		end
	end)
	if not suc then
		warn("Failed to save data for player " .. player.Name .. ": " .. err)
	end
end)

