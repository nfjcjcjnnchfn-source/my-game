local beamtransparency = script.Parent.BeamTransparency

beamtransparency:GetPropertyChangedSignal("Value"):Connect(function()
	script.Parent.Transparency = NumberSequence.new{
		NumberSequenceKeypoint.new(0, beamtransparency.Value),
		NumberSequenceKeypoint.new(1, beamtransparency.Value)
	}
end)