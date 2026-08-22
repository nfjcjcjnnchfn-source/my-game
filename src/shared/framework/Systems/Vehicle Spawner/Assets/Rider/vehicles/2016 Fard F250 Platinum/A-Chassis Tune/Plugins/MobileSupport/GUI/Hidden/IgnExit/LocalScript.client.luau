script.Parent.MouseButton1Down:Connect(function()
	
	local GuiService = game:GetService("GuiService")
	local character = game.Players.LocalPlayer.Character
	local humanoid = character:WaitForChild("Humanoid")
	
	GuiService.TouchControlsEnabled = true
	humanoid.Sit = false
	
end)