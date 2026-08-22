wait()


----------------------/-/- Misc. -\-\----------------------

local HitchEvent = script.Parent.HitchEventObject.Value
local gui = script.Parent.GUI.GUI.Main

local mouse = game.Players.LocalPlayer:GetMouse()
local attachMode = false

mouse.Button1Down:Connect(function()
	if attachMode == true then
		local part = mouse.Target
		if part.Name == "Hitch" then
			HitchEvent:FireServer("AttachHitch".. script.Parent.LowercaseUsername.Value, part)
			attachMode = false
			gui.Parent.Parent.Parent.CancelInfo.Visible = false
		end
	end
end)

game:GetService("UserInputService").InputBegan:connect(function(inputObject, gameProcessedEvent)
	if inputObject.KeyCode == Enum.KeyCode.X then
		if attachMode == true then
			attachMode = false
			gui.Parent.Parent.Parent.CancelInfo.Visible = false
		end
	end
end)

gui.Exit.MouseButton1Down:Connect(function() gui.Parent:Destroy() end)

gui.Attach.MouseButton1Down:Connect(function() gui.Parent.Parent.Parent.CancelInfo.Visible = true attachMode = true end)
gui.Detach.MouseButton1Down:Connect(function() HitchEvent:FireServer("DetachHitch".. script.Parent.LowercaseUsername.Value) end)

