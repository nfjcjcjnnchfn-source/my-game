return function(transform_data)
	if transform_data.CustomDesc then
		return transform_data.CustomDesc
	end
	local end_text = "x" .. transform_data.Multiplier.. " "
	if transform_data.BoostingType == "HPANDDMG" then
		end_text = end_text .. " HP & DMG."
		return end_text
	else
		return end_text .. transform_data.BoostingType .. "."
	end
end