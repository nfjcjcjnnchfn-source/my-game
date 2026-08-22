local d1 = Instance.new("Motor", script.Parent.Parent.Misc.D1.SS)
local d2 = Instance.new("Motor", script.Parent.Parent.Misc.D2.SS)
local d3 = Instance.new("Motor", script.Parent.Parent.Misc.D3.SS)
local fl = Instance.new("Motor", script.Parent.Parent.Misc.FL.SS)
local fr = Instance.new("Motor", script.Parent.Parent.Misc.FR.SS)

fl.MaxVelocity = 0.03
fl.Part0 = script.Parent.FL
fl.Part1 = fl.Parent

fr.MaxVelocity = 0.03
fr.Part0 = script.Parent.FR
fr.Part1 = fr.Parent

d1.MaxVelocity = 0.03
d1.Part0 = script.Parent.D1
d1.Part1 = d1.Parent

d2.MaxVelocity = 0.03
d2.Part0 = script.Parent.D2
d2.Part1 = d2.Parent

d3.MaxVelocity = 0.03
d3.Part0 = script.Parent.D3
d3.Part1 = d3.Parent

