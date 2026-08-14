local SoundService = game:GetService("SoundService")

local EventFrame = {};
EventFrame.Conncetions = {};

function EventFrame:Init()
	local MainGui = game.Players.LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local event_frame = MainGui:WaitForChild("Event_Frame")
	local close = event_frame:WaitForChild("Close")
	local cnnc
	cnnc = close.Activated:Connect(function()
		event_frame.Visible = false
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
	end)
	table.insert(EventFrame.Conncetions, cnnc)
end

function EventFrame:Stop()
	for _, conn in EventFrame.Conncetions do
		conn:Disconnect()
	end
	EventFrame.Conncetions = {};
end

return EventFrame