return function(Char: Model)
	for _, v in Char:GetDescendants() do
		if v:IsA("BasePart") then
			v.CollisionGroup = "Player"
		end
	end
end