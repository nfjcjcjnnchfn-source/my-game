local button = script.Parent

button.MouseClick:Connect(function()
	if script.Parent.Parent.Transparency == 0 then
		script.Parent.Parent.Transparency = 1
		script.Parent.Parent.Parent.Stand2.Transparency = 0
		script.Parent.Parent.CanCollide = false

	end
	end
)