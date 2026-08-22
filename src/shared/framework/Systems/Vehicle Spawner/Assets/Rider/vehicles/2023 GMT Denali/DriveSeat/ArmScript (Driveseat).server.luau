--Variables
local car = script.Parent.Parent
local Misc = car.Misc
--

--Script
script.Parent.ChildAdded:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
	local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Arm"].Transparency = 0
	Misc.FakeLimbs["Right Arm"].Transparency = 0
		heman["Left Arm"].Transparency = 1
		heman["Right Arm"].Transparency = 1
		Misc.FakeLimbs.Shirt.ShirtTemplate = heman.Shirt.ShirtTemplate
	end
end)

script.Parent.ChildRemoved:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
		local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Arm"].Transparency = 1
	Misc.FakeLimbs["Right Arm"].Transparency = 1
		heman["Left Arm"].Transparency = 0
		heman["Right Arm"].Transparency = 0
	end
end)
--