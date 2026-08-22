--Variables
local car = script.Parent.Parent
local Misc = car.Misc

--Script
script.Parent.ChildAdded:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
	local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Arm"].Transparency = 0
		Misc.FakeLimbs["Right Arm"].Transparency = 0
		if heman:FindFirstChild("Left Arm") then
			Misc.FakeLimbs["Left Arm"].Color = heman["Left Arm"].Color
		else
			Misc.FakeLimbs["Left Arm"].Color = heman["LeftUpperArm"].Color
		end
		if heman:FindFirstChild("Right Arm") then
			Misc.FakeLimbs["Right Arm"].Color = heman["Right Arm"].Color
		else
			Misc.FakeLimbs["Right Arm"].Color = heman["RightUpperArm"].Color
		end
		if heman:FindFirstChild("Left Arm") then
			heman["Left Arm"].Transparency = 1
			heman["Right Arm"].Transparency = 1
		else
			heman["LeftUpperArm"].Transparency = 1
			heman["LeftLowerArm"].Transparency = 1
			heman["RightUpperArm"].Transparency = 1
			heman["RightLowerArm"].Transparency = 1
		end
		Misc.FakeLimbs.Shirt.ShirtTemplate = heman.Shirt.ShirtTemplate
	end
end)

script.Parent.ChildRemoved:connect(function(child)
	wait()
	
	if child.Name == "SeatWeld" then
		local heman = child.Part1.Parent
	Misc.FakeLimbs["Left Arm"].Transparency = 1
	Misc.FakeLimbs["Right Arm"].Transparency = 1
		if heman:FindFirstChild("Left Arm") then
			heman["Left Arm"].Transparency = 0
			heman["Right Arm"].Transparency = 0
		else
			heman["LeftUpperArm"].Transparency = 0
			heman["LeftLowerArm"].Transparency = 0
			heman["RightUpperArm"].Transparency = 0
			heman["RightLowerArm"].Transparency = 0
		end
	end
end)
--