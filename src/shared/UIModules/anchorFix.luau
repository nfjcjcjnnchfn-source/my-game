local anchorFix = {}

function anchorFix.set(gui, anchor)
	local current = gui.AnchorPoint
	local dx = anchor.X - current.X
	local dy = anchor.Y - current.Y
	local size = gui.Size
	local position = gui.Position
	gui.Position = UDim2.new(
		position.X.Scale + size.X.Scale * dx,
		position.X.Offset + size.X.Offset * dx,
		position.Y.Scale + size.Y.Scale * dy,
		position.Y.Offset + size.Y.Offset * dy
	)
	gui.AnchorPoint = anchor
end

function anchorFix.center(gui)
	anchorFix.set(gui, Vector2.new(0.5, 0.5))
end

return anchorFix