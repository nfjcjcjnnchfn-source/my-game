return function(container: ScrollingFrame)
	for _, itm in container:GetChildren() do
		if not itm:IsA("TextButton") or itm.Name == "Template" then continue end
		itm:Destroy()
	end
end