-- LocalScript внутри ImageLabel (упрощённый, т.к. всё настроено в Studio)
local RunService = game:GetService("RunService")
local image = script.Parent

local DURATION = 1.25
local degreesPerSecond = 360 / DURATION

local connection
connection = RunService.RenderStepped:Connect(function(deltaTime)
	image.Rotation = (image.Rotation + degreesPerSecond * deltaTime) % 360
end)

image.Destroying:Connect(function()
	if connection then
		connection:Disconnect()
	end
end)