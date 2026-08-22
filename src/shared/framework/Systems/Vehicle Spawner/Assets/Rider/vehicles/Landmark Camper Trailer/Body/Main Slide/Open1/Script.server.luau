local function myfunction()
	local g = script.Parent.Parent.Closed:GetChildren()
	local y = script.Parent.Parent.Open:GetChildren()

	-- Enable Open parts
	for i = 1, #y do
		if y[i].Name == "Part" or y[i].Name == "Color" then	
			y[i].Transparency = 0
			y[i].CanCollide = true
			local gui = y[i]:FindFirstChild("SurfaceGui")
			if gui then
				gui.Enabled = true
			end
		end
	end

	-- Disable Closed parts
	for i = 1, #g do
		if g[i].Name == "Part" or g[i].Name == "Color" then	
			g[i].Transparency = 1
			g[i].CanCollide = false
			local gui = g[i]:FindFirstChild("SurfaceGui")
			if gui then
				gui.Enabled = false
			end
		end
	end

	script.Parent.Parent.Close1.BrickColor = BrickColor.new("Bright red")
	script.Parent.BrickColor = BrickColor.new("Lime green")
end

script.Parent.ProximityPrompt.Triggered:Connect(myfunction)
