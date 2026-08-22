wait(1)

script.TowHitchGUI.Name = "TowHitchGUI".. script.Parent.LowercaseUsername.Value
local A = script:FindFirstChild("TowHitchGUI".. script.Parent.LowercaseUsername.Value)

script.Parent.ClickDetector.MouseClick:Connect(function(player)
	if player.Name:lower()== script.Parent.LowercaseUsername.Value  then
		if player.PlayerGui:FindFirstChild(A) then
			player.PlayerGui.A:Destroy()
		end
		local gui = A:Clone()
		gui.Parent = player.PlayerGui
		gui.HitchEventObject.Value = script.Parent.Parent.TowHitchSystem.HitchEvent
	end
end)
