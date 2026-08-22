--Variables
local car = script.Parent.Parent
local Misc = car.Misc
--

--Script
script.Parent.ChildAdded:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
	local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Leg"].Transparency = 0
		if heman:FindFirstChild("Left Leg") then
			Misc.FakeLimbs["Right Leg"].Transparency = 0
			Misc.FakeLimbs["Left Leg"].Color = heman["Left Leg"].Color
			Misc.FakeLimbs["Right Leg"].Color = heman["Right Leg"].Color
			heman["Left Leg"].Transparency = 1
			heman["Right Leg"].Transparency = 1
		else
			Misc.FakeLimbs["Right Leg"].Transparency = 0
			Misc.FakeLimbs["Left Leg"].Color = heman["LeftUpperLeg"].Color
			Misc.FakeLimbs["Right Leg"].Color = heman["RightUpperLeg"].Color
			Misc.FakeLimbs["Left Leg"].Color = heman["LeftLowerLeg"].Color
			Misc.FakeLimbs["Right Leg"].Color = heman["RightLowerLeg"].Color
			
			heman["LeftUpperLeg"].Transparency = 1
			heman["RightUpperLeg"].Transparency = 1
			heman["LeftLowerLeg"].Transparency = 1
			heman["RightLowerLeg"].Transparency = 1
		end
		
		Misc.FakeLimbs.Pants.PantsTemplate = heman.Pants.PantsTemplate
	end
end)

script.Parent.ChildRemoved:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
		local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Leg"].Transparency = 1
	Misc.FakeLimbs["Right Leg"].Transparency = 1
		if heman:FindFirstChild("Left Leg") then
			heman["Left Leg"].Transparency = 0
			heman["Right Leg"].Transparency = 0
		else
			heman["LeftUpperLeg"].Transparency = 0
			heman["RightUpperLeg"].Transparency = 0
			heman["LeftLowerLeg"].Transparency = 0
			heman["RightLowerLeg"].Transparency = 0
		end
	end
end)
--