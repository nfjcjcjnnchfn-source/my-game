local button = script.Parent

local originalSize = button.Size
local enlargedSize = UDim2.new(originalSize.X.Scale * 1.2, originalSize.X.Offset * 1.2, originalSize.Y.Scale * 1.2, originalSize.Y.Offset * 1.2)

local function onEntered()
	button.Size = enlargedSize
end

local function onLeft()
	button.Size = originalSize
end

button.MouseEnter:Connect(onEntered)
button.MouseLeave:Connect(onLeft)