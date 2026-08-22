local door1 = Instance.new("Motor", script.Parent.Parent.Misc.DOOR1.Door.SS) -- Side Door

local door2 = Instance.new("Motor", script.Parent.Parent.Misc.DOOR2.SS) -- Rear Door

door1.MaxVelocity = 0.03
door1.Part0 = script.Parent.DOOR1
door1.Part1 = door1.Parent

door2.MaxVelocity = 0.009
door2.Part0 = script.Parent.DOOR2
door2.Part1 = door2.Parent