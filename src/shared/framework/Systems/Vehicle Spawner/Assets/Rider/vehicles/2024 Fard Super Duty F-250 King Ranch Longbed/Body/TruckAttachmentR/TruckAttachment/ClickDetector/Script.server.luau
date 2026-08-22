script.Parent.MouseClick:Connect(function(plr)
	local ov = plr:FindFirstChild('TruckAttachment')
	if not ov then
		ov = Instance.new('ObjectValue', plr)
		ov.Name = 'TruckAttachment'
	end
	ov.Value = script.Parent.Parent.Connection
end)