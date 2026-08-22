wait(1)

local prompt = script.Parent:WaitForChild("ProximityPrompt")
local MarketplaceService = game:GetService("MarketplaceService")

local GAMEPASS_ID = 1350929395 -- 🔁 Replace with your actual Gamepass ID

prompt.Triggered:Connect(function(player)
	local success, ownsPass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, GAMEPASS_ID)
	end)

	if success and ownsPass then
		if player.PlayerGui:FindFirstChild("TowBedGui") then
			player.PlayerGui.TowBedGui:Destroy()
		end

		local gui = script.TowBedGui:Clone()
		gui.Parent = player.PlayerGui
		gui.WinchEventObject.Value = script.Parent.Parent.BedSystem.WinchEvent
		gui.BedEventObject.Value = script.Parent.Parent.BedSystem.BedEvent
	else
		-- Optional: Show a message instead of kicking
		local message = Instance.new("Message", player.PlayerGui)
		message.Text = "You need the Truck Gamepass to use this feature."
		wait(2)
		message:Destroy()
	end
end)
