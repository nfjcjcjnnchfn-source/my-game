game.ReplicatedStorage.EquipTool.OnServerEvent:Connect(function(player, toolName)
	local tool = game.ServerStorage.Tools:FindFirstChild(toolName.Name)
	tool:Clone().Parent = player.Backpack
end)