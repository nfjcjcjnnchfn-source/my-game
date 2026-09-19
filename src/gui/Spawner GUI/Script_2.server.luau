wait(1)
local P = script.Parent
P.Paint.MouseButton1Click:connect(function()
	P.Paint.Color.Visible = not P.Paint.Color.Visible
end)
P.Alert.OK.MouseButton1Click:connect(function()
	P.Alert.Visible = false
end)
