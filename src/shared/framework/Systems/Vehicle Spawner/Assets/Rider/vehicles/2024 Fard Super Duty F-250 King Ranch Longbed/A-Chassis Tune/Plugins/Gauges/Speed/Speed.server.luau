script.Parent.OnServerEvent:connect(function(player,speedf)
	local car = script.Parent.Parent
	car.Misc.Speedo.N.N.CurrentAngle = speedf
	
	
end)