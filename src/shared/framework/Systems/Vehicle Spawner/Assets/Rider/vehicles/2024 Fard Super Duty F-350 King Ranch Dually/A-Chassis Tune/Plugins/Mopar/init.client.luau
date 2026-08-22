local mouse = game.Players.LocalPlayer:GetMouse()
car = script.Parent.Car.Value
local handler = car.Main
local b = script.Parent.Radio.Radio.Play
local p = script.Parent.Radio.Radio.Stop
local d = script.Parent.Radio.Radio.Pause
local u = script.Parent.Radio.Radio.VolumeUp
local v = script.Parent.Radio.Radio.VolumeDown
local id = script.Parent.Radio.Radio.ID.Text
local home = script.Parent.Radio.Hom
local radio = script.Parent.Radio.Rad
local nav = script.Parent.Radio.Nav
local vol = 1
local open = true
b.MouseButton1Click:connect(function()
	local id = script.Parent.Radio.Radio.ID.Text
	local pitch = script.Parent.Radio.Radio.Pitch.Text
	local dist = script.Parent.Radio.Radio.Dist.Text
	handler:FireServer("Play",id,pitch,dist)
	script.Parent.Radio.Parent.Radio.Home.Radio.ID.Text = game:GetService("MarketplaceService"):GetProductInfo(id).Name
	script.Parent.Radio.Radio.Title.Text = game:GetService("MarketplaceService"):GetProductInfo(id).Name
	script.Parent.Radio.Parent.Radio.Home.Top.Device.Text = "Damper's IPhone connected"
end)


d.MouseButton1Click:connect(function()
	handler:FireServer("Pause")

end)

u.MouseButton1Click:connect(function()
	vol = vol + 1
	handler:FireServer("Vup",vol)


end)


v.MouseButton1Click:connect(function()
	vol = vol - 1
	handler:FireServer("Vdown",vol)

end)

p.MouseButton1Click:connect(function()
	
	script.Parent.Radio.Radio.Title.Text = " "
	script.Parent.Radio.Radio.ID.Text = " "
	script.Parent.Radio.Parent.Radio.Home.Top.Device.Text = "No Device Connected"
	script.Parent.Radio.Parent.Radio.Home.Radio.ID.Text = " "
	handler:FireServer("Stop")

end)

home.MouseButton1Click:connect(function()
	script.Parent.Radio.Radio.Visible = false
	script.Parent.Radio.Home.Visible = true
	script.Parent.Radio.Navigation.Visible = false
	handler:FireServer("Home")
end)
radio.MouseButton1Click:connect(function()
	script.Parent.Radio.Radio.Visible = true
	script.Parent.Radio.Home.Visible = false
	script.Parent.Radio.Navigation.Visible = false
	handler:FireServer("Radio")
end)
nav.MouseButton1Click:connect(function()
	script.Parent.Radio.Radio.Visible = false
	script.Parent.Radio.Home.Visible = false
	script.Parent.Radio.Navigation.Visible = true
	handler:FireServer("Nav")
end)
mouse.KeyUp:connect(function (key)
	key = string.lower(key)
	if key == "n" then
		if open == true then
			script.Parent.Radio.Visible = true
			open = false
		else
			script.Parent.Radio.Visible = false
			open = true
		end
	end
end)