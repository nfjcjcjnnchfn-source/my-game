local P = script.Parent
local player = P.Parent.Parent
local B = P.B
B.MouseButton1Click:connect(function()
	if game.Workspace:FindFirstChild(player.Name.."'s Car") then
		game.Workspace[player.Name.."'s Car"]:Destroy()
		B.Text = "Car Vehicle"
		wait(2)
		B.Text = "Delete Vehicle"
	else
		B.Text = "No vehicle found!"
		wait(2)
		B.Text = "Delete Vehicle"
	end
end)
