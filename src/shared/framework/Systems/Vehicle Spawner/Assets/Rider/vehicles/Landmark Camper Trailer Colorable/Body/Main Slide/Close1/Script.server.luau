local function myfunction()
	local g = script.Parent.Parent.Closed:GetChildren()
	local y = script.Parent.Parent.Open:GetChildren()

	-- Disable Open parts
	for i = 1, #y do
		if y[i].Name == "Part" or y[i].Name == "Color" then	
			y[i].Transparency = 1
			y[i].CanCollide = false
			local gui = y[i]:FindFirstChild("SurfaceGui")
			if gui then
				gui.Enabled = false
			end
		end
	end

	-- Enable Closed parts
	for i = 1, #g do
		if g[i].Name == "Part" or g[i].Name == "Color" then	
			g[i].Transparency = 0
			g[i].CanCollide = true
			local gui = g[i]:FindFirstChild("SurfaceGui")
			if gui then
				gui.Enabled = true
			end
		end
	end

	script.Parent.Parent.Open1.BrickColor = BrickColor.new("Bright green")
	script.Parent.BrickColor = BrickColor.new("Really red")
end

script.Parent.ProximityPrompt.Triggered:Connect(myfunction)
