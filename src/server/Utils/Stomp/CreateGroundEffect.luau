local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local RemoteEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("PlayEffect")
local CreateStompEffect = require(script.Parent:WaitForChild("CreateStompEffect"))

return function(character)
	CreateStompEffect.Create(character)
	local root = character.PrimaryPart
	local Part = Instance.new("Part",workspace)
	Part.Anchored = true
	Part.CanCollide = false
	Part.Transparency = 1
	local ScaleFactor = character.Humanoid.BodyHeightScale.Value > 1 and character.Humanoid.BodyHeightScale.Value or 1
	Part.CFrame = root.CFrame-Vector3.new(0, root.Position.Y - character.LeftFoot.Position.Y, 0)
	Part.Size = Vector3.new(character.Humanoid.BodyHeightScale.Value*5,0,character.Humanoid.BodyHeightScale.Value*5)
	local PartDecal = Instance.new("Decal",Part)
	PartDecal.Face = Enum.NormalId.Top
	PartDecal.Texture = "rbxassetid://29268434"
	RemoteEvent:FireAllClients("GroundStomp", root.Position, character.Humanoid.BodyHeightScale.Value)
	Debris:AddItem(Part,7)
end