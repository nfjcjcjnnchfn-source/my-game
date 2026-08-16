local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Cool = {};
Cool.conns = {}

function Cool:Init()
	local Player = Players.LocalPlayer
	local Mouse = Player:GetMouse()
	local CoolGui = Player.PlayerGui:WaitForChild("COOL",20)
	local CoolFrame = CoolGui:WaitForChild("Frame")
	local Conn
	Conn = RunService.Heartbeat:Connect(function()
		local mouse_target = Mouse.Target
		if mouse_target and mouse_target.Parent and mouse_target.Parent:IsA("Model") and Players:GetPlayerFromCharacter(mouse_target.Parent) then
			local plety = Players:GetPlayerFromCharacter(mouse_target.Parent)
			local title = plety.Character:FindFirstChild("Head"):FindFirstChild("TitleGui")
			CoolFrame.Frame.Rank.Text = title.tlRank.Text
			CoolFrame.Frame.Fame.Text = title.FameTxt.Text
			CoolFrame.Frame:FindFirstChild('Name').Text = title.tlName.Text
			CoolFrame.Visible = true
			CoolFrame.Position = UDim2.new(0, Mouse.X, 0, Mouse.Y)
			local is_staff = plety:GetRankInGroupAsync(34674811) >= 200
			if is_staff then
				CoolFrame.StaffFrame.Visible = true
			else
				CoolFrame.StaffFrame.Visible = false
			end
		else
			CoolFrame.Visible = false
		end
	end)
	table.insert(Cool.conns, Conn)
end

function Cool:Stop()
	for _, cnn in Cool.conns do
		cnn:Disconnect()
	end
	Cool.conns = {}
end

return Cool;