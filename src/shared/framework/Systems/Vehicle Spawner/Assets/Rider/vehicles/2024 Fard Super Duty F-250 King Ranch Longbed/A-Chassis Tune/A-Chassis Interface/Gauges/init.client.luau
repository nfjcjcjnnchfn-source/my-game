repeat wait() until script.Parent:FindFirstChild("Values")

script.Parent.Values.Velocity.Changed:Connect(function()
	script.GaugeFE:FireServer("Speed", ((math.floor(((10/12) * (60/88)) * script.Parent.Values.Velocity.Value.Magnitude))))
end)

script.Parent.Values.PBrake.Changed:Connect(function()
	script.GaugeFE:FireServer("PBrake", script.Parent.Values.PBrake.Value)
end)
