local F = {}
local DriveSeat = script.Parent.Parent:WaitForChild("DriveSeat")
local car = DriveSeat.Parent
local cam = script.Parent.Parent

local Body = script.Parent.Parent:WaitForChild("Body")
local mic = cam.Misc

F.Play = function(value,p,d)
	DriveSeat.Audio.SoundId = "rbxassetid://"..value
	DriveSeat.Audio.PlaybackSpeed = p
	DriveSeat.Audio.D.Level = d
	DriveSeat.Audio.Playing = true
	Body.Radio.S.Background.Radio.Audio.Text = game:GetService("MarketplaceService"):GetProductInfo(value).Name
	Body.Radio.S.Background.Radio.Device.Text = "Damper's IPhone connected"
	Body.Radio.S.Background.Radio.ID.Text = value
	Body.Radio.S.Background.Home.Top.Device.Text = "Damper's IPhone connected"
	Body.Radio.S.Background.Home.Radio.ID.Text = game:GetService("MarketplaceService"):GetProductInfo(value).Name
end

F.Pause = function()
	DriveSeat.Audio.Playing = false
end

F.Stop = function()
	DriveSeat.Audio.Playing = false
	
	DriveSeat.Audio.SoundId = "rbxassetid://0"
	Body.Radio.S.Background.Radio.Audio.Text = " "
	Body.Radio.S.Background.Radio.Device.Text = "No Device Connected"
	Body.Radio.S.Background.Radio.ID.Text = "ID here"
	Body.Radio.S.Background.Home.Top.Device.Text = "No Device connected"
	Body.Radio.S.Background.Home.Radio.ID.Text = " "
end

local vol = DriveSeat.Audio.Volume
F.Vup = function(vol)
	DriveSeat.Audio.Volume = vol
	
end

F.Vdown = function(vol)
	DriveSeat.Audio.Volume = vol
end

F.Home = function(vol)
	Body.Radio.S.Background.Home.Visible = true
	Body.Radio.S.Background.Radio.Visible = false
	Body.Radio.S.Background.Navigation.Visible = false
end

F.Radio = function(vol)
	Body.Radio.S.Background.Home.Visible = false
	Body.Radio.S.Background.Radio.Visible = true
	Body.Radio.S.Background.Navigation.Visible = false
end

F.Nav = function(vol)
	Body.Radio.S.Background.Home.Visible = false
	Body.Radio.S.Background.Radio.Visible = false
	Body.Radio.S.Background.Navigation.Visible = true
end

script.Parent.OnServerEvent:connect(function(pl,Fnc,...)
	F[Fnc](...)
end)