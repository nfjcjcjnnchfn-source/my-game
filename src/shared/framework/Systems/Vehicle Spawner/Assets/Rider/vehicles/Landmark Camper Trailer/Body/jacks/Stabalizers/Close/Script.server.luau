function onClicked()
        script.Parent.Parent.Door.Transparency= 1
	    wait(0.1)
	    script.Parent.Parent.Door.Transparency= 0.8
	    wait(0.1)
	    script.Parent.Parent.Door.Transparency= 0.6
	    wait(0.1)
	    script.Parent.Parent.Door.Transparency= 0.4
	    wait(0.1)
	    script.Parent.Parent.Door.Transparency= 0.2
	    wait(0.1)
        script.Parent.Parent.Door.Transparency= 0
		script.Parent.Parent.Door.CanCollide= true 
		script.Parent.Parent.Door2.Transparency= 1
		wait(0.1)
		script.Parent.Parent.Door2.Transparency= 0.8
		wait(0.1)
		script.Parent.Parent.Door2.Transparency= 0.6
		wait(0.1)
		script.Parent.Parent.Door2.Transparency= 0.4
		wait(0.1)
		script.Parent.Parent.Door2.Transparency= 0.2
		wait(0.1)
		script.Parent.Parent.Door2.Transparency= 0
		script.Parent.Parent.Door2.CanCollide= true 
end 
script.Parent.ClickDetector.MouseClick:connect(onClicked)