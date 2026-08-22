local car = script.Parent.Parent
local F = {}

F.updateSounds = function(tbl)
	for _,i in pairs(tbl) do
		if i[2]~=i[1].Pitch then i[1].Pitch = i[2] end
		if i[3]~=i[1].Volume then i[1].Volume = i[3] end
	end
end

F.playSound = function(snd)
	snd:Play()
end

F.stopSound = function(snd)
	snd:Stop()
end

script.Parent.OnServerEvent:connect(function(pl,Fnc,...)
	F[Fnc](...)
end)

car.DriveSeat.ChildRemoved:connect(function(child)
	if child.Name=="SeatWeld" then
		F.stopSound(car.Body.Exh.RevA)
		F.stopSound(car.Body.Exh.RevB)
		F.stopSound(car.Body.Exh.RelA)
		F.stopSound(car.Body.Exh.RelB)
		F.stopSound(car.Body.Exh.RmbA)
		F.stopSound(car.Body.Exh.RmbB)
		F.stopSound(car.Body.Exh.Idle)
	end
end)