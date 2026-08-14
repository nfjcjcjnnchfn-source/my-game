return function(plr: Player)
	task.spawn(function()
		local char = plr.Character
		if char then
			for _, pt in char:GetDescendants() do
				if pt.Name == "HAND_AURA_EFFECT  " then
					pt:Destroy()
				end
			end
		end
	end)
end