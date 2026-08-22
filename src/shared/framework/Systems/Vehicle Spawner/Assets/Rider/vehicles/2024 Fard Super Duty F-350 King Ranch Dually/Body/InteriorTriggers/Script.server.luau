local event = script.Parent:WaitForChild("OverrideTriggers")
local cstate = false
local fstate = false

script.Parent.CenterTrigger.ClickDetector.MouseClick:Connect(function()
	cstate = not cstate
	event:Fire(cstate, "Center")
end)

script.Parent.FrontTrigger.ClickDetector.MouseClick:Connect(function()
	fstate = not fstate
	event:Fire(fstate, "Front")
end)
