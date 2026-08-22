script.Parent.OnServerEvent:Connect(function(plr, Type, value)
	if Type == "Speed" then
		script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Speed.Text = math.floor(script.Parent.Parent.Parent.Car.Value.DriveSeat.Velocity.Magnitude*(10/12) * 60/88)
	end
	if Type == "Gear" then
		if value == 0 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "N"
		elseif value == -1 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "R"
		elseif value == 1 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S1"
		elseif value == 2 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S2"
		elseif value == 3 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S3"
		elseif value == 4 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S4"
		elseif value == 5 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S5"
		elseif value == 6 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S6"
		elseif value == 7 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S7"
		elseif value == 8 then
			script.Parent.Parent.Parent.Car.Value.Body.Display.AudiGauge.GaugeDisplay.VirtualSystem.Gear.Text = "S8"
		end
	end
end)

