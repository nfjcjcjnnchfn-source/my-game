wait(1)
local WeldPart = nil
local WinchingIn = false

function Weld(x, y, name)
	local weld = Instance.new("Weld") 
	weld.Part0 = x
	weld.Part1 = y
	local CJ = CFrame.new(x.Position) 
	weld.C0 = x.CFrame:inverse() * CJ  
	weld.C1 = y.CFrame:inverse() * CJ  
	weld.Parent = script.Parent.HitchPart	
	if name then weld.Name = name end
end

script.Parent.HitchEvent.OnServerEvent:Connect(function(p, var, part)
	if var == "AttachHitch".. script.Parent.LowercaseUsername.Value and part:IsA("BasePart") then
		script.Parent.HitchPart.BallSocketConstraint.Attachment0 = script.Parent.HitchPart.Attachment
		local A2 = Instance.new("Attachment", part)
		script.Parent.HitchPart.BallSocketConstraint.Attachment1 = A2
		WeldPart = part

	elseif var == "DetachHitch".. script.Parent.LowercaseUsername.Value then
		script.Parent.HitchPart.BallSocketConstraint.Attachment1 = nil

	end
end)