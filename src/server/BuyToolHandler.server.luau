game.ReplicatedStorage.BuyEvent.OnServerEvent:Connect(function(player, toolName, price)
	player.leaderstats.Money.Value -= price
	if player:FindFirstChild("OwnedTools") then
		local folder = player.OwnedTools
		local value = Instance.new("StringValue")
		value.Name = toolName.Name
		value.Parent = folder
	end
end)