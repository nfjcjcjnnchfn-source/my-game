return function(itm, scale_offset: number)
	task.spawn(function()
		local original_size = itm.Size

		local scaled_keypoints = table.create(#original_size.Keypoints)
		for i, kp in ipairs(original_size.Keypoints) do
			scaled_keypoints[i] = NumberSequenceKeypoint.new(
				kp.Time,
				kp.Value * scale_offset,
				kp.Envelope * scale_offset
			)
		end

		itm.Size = NumberSequence.new(scaled_keypoints)
	end)
end