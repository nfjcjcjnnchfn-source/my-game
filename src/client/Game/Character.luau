local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Character = {};

local TransformFolder = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Transform")
local Event = TransformFolder:WaitForChild("Event")

function Character.Init()
	Event.OnClientEvent:Connect(function(f)
		if f == 1 then
			local currentchar = game.Players.LocalPlayer.Character
			workspace.CurrentCamera.CameraSubject = currentchar:WaitForChild("Humanoid")
		end
	end)
end

return Character;