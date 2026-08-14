return function (setting_btn: Frame, val)
	if type(val) == "boolean" then
		local switch_btn = setting_btn:FindFirstChild("button")
		if switch_btn then
			switch_btn:FindFirstChild("Negative_Img").Visible = not val
			switch_btn:FindFirstChild("tlValue").Visible = val
		end
	end
end