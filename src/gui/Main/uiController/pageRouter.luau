local pageRouter = {}

function pageRouter.create(container, config)
	local pages = {}
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("ScrollingFrame") and child.Name ~= config.selectionFrame then
			pages[child.Name] = child
			child.Visible = false
		end
	end

	local current = nil

	local function show(name)
		local page = pages[name]
		if not page or page == current then
			return
		end
		if current then
			current.Visible = false
		end
		page.Visible = true
		current = page
	end

	show(config.defaultPage)

	return {
		pages = pages,
		show = show,
	}
end

return pageRouter