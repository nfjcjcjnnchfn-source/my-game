local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local Remotes = ReplicatedStorage:WaitForChild("Events")
local CodesEvents = Remotes:WaitForChild("Codes")
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local ErrorSound = LocalSoundStorage:WaitForChild("Error_Sound")
local PurchaseSound = LocalSoundStorage:WaitForChild("GamePassSuccess_Sound")
local ReedemCode = CodesEvents:WaitForChild("Reedem")

local LocalPlayer = Players.LocalPlayer

local CodesFrame = {};
local Connections = {};

function CodesFrame:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local CodesFrame = MainGui:WaitForChild("Codes_Frame")
	local CloseBtn = CodesFrame:WaitForChild("Close")
	local CodesCorner = CodesFrame:WaitForChild("Codes")
	local ReedemBtn = CodesCorner:WaitForChild("Main"):WaitForChild("Reedem"):WaitForChild("Main"):WaitForChild("Reedem")
	
	local RedemConn
	local CloseConn
	
	CloseConn = CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		CodesFrame.Visible = false
	end)
	
	RedemConn = ReedemBtn.Activated:Connect(function()
		ClickSound:Play()
		local RedemResult = ReedemCode:InvokeServer(CodesCorner:WaitForChild("Main"):WaitForChild("TextBox").Text)
		if RedemResult then
			if RedemResult[2] then
				PurchaseSound:Play()
			end
			CodesCorner:WaitForChild("Main"):WaitForChild("TextBox").Text = RedemResult[1]
		else
			ErrorSound:Play()
			CodesCorner:WaitForChild("Main"):WaitForChild("TextBox").Text = "This code does not exist."
		end
	end)
	
	table.insert(Connections, CloseConn)
	table.insert(Connections, RedemConn)
end

function CodesFrame:Stop()
	if #Connections > 0 then
		for i = 1, #Connections do
			Connections[i]:Disconnect();
		end
		Connections = {};
	end
end

return CodesFrame;