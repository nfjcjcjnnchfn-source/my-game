script.Parent.OnServerEvent:connect(function(player,rpmf)
	local car = script.Parent.Parent
	car.Misc.Tach.M.M.CurrentAngle = rpmf
end)