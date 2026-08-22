wait(1)

local prompt = script.Parent:WaitForChild("ProximityPrompt")

prompt.Triggered:Connect(function(player)
	if player:GetRankInGroup(0) >= 0 or player:GetRankInGroup(0) >= 30 then -- Replace 0 with actual group ID
		if player.PlayerGui:FindFirstChild("TowBedGui") then
			player.PlayerGui.TowBedGui:Destroy()
		end
		local gui = script.TowBedGui:Clone()
		gui.Parent = player.PlayerGui
		gui.WinchEventObject.Value = script.Parent.Parent.BedSystem.WinchEvent
		gui.BedEventObject.Value = script.Parent.Parent.BedSystem.BedEvent
	end
end)
