local rl = Instance.new("Motor", script.Parent.Parent.Misc.RL.SS) --doors

rl.MaxVelocity = 0.03
rl.Part0 = script.Parent.RL
rl.Part1 = rl.Parent

script:Destroy()