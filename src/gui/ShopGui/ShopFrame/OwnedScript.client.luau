game.ReplicatedStorage.OwnedTool.OnClientEvent:Connect(function(i)
	local ToolFrame = script.Parent:FindFirstChild(i)
	local button = ToolFrame.BuyButton
	button.Text = "Equip"
	button.BackgroundColor3 = Color3.fromRGB(132, 255, 130)
end)