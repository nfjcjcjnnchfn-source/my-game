wait()

----------------------/-/- Misc. -\-\----------------------

WinchEvent = script.Parent.WinchEventObject.Value
BedEvent = script.Parent.BedEventObject.Value
gui = script.Parent.Main

----------------------/-/- Close Button -\-\----------------------

gui.Exit.MouseButton1Down:Connect(function() gui.Parent:Destroy() end)

----------------------/-/- Tow Buttons -\-\----------------------

gui.Up.MouseButton1Down:Connect(function() BedEvent:FireServer("Up") end)
gui.Down.MouseButton1Down:Connect(function() BedEvent:FireServer("Down") end)

gui.Attach.MouseButton1Down:Connect(function() WinchEvent:FireServer("Attach") end)
gui.Detach.MouseButton1Down:Connect(function() WinchEvent:FireServer("Detach") end)

gui.Weld.MouseButton1Down:Connect(function() WinchEvent:FireServer("Weld") end)
gui.Release.MouseButton1Down:Connect(function() WinchEvent:FireServer("Release") end)

gui.In.MouseButton1Down:Connect(function() WinchEvent:FireServer("In start") end)
gui.Stop.MouseButton1Down:Connect(function() WinchEvent:FireServer("In stop") end)
