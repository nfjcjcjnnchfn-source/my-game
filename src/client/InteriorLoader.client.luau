local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local checkInterval = 0.5
local currentZone = nil

local Interiors = ReplicatedStorage:WaitForChild("Interiors")
local InteriorZones = Workspace:WaitForChild("InteriorZones")
local LoadedInteriors = Workspace:WaitForChild("LoadedInteriors")

local character = nil
local rootPart = nil

local function onCharacterAdded(newCharacter)
	character = newCharacter
	rootPart = newCharacter:WaitForChild("HumanoidRootPart")
end

if player.Character then
	onCharacterAdded(player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

local function isPlayerInZone(playerPosition, zone)
	local zoneCFrame = zone.CFrame
	local zoneSize = zone.Size / 2
	local minBound = zoneCFrame.Position - zoneSize
	local maxBound = zoneCFrame.Position + zoneSize

	return (playerPosition.X >= minBound.X and playerPosition.X <= maxBound.X) and
		(playerPosition.Y >= minBound.Y and playerPosition.Y <= maxBound.Y) and
		(playerPosition.Z >= minBound.Z and playerPosition.Z <= maxBound.Z)
end

local function loadInterior(interiorName)
	local interior = Interiors:FindFirstChild(interiorName)
	if interior then
		local clonedInterior = interior:Clone()
		clonedInterior.Parent = LoadedInteriors
		clonedInterior.Name = interiorName
	end
end

local function unloadInterior(interiorName)
	local loadedInterior = LoadedInteriors:FindFirstChild(interiorName)
	if loadedInterior then
		loadedInterior:Destroy()
	end
end

local function checkProximity()
	if not character or not rootPart or not rootPart.Parent then return end
	local playerPosition = rootPart.Position

	for _, zone in ipairs(InteriorZones:GetChildren()) do
		if zone:IsA("BasePart") then
			local inZone = isPlayerInZone(playerPosition, zone)
			if inZone and currentZone ~= zone.Name then
				if currentZone then
					unloadInterior(currentZone)
				end
				currentZone = zone.Name
				loadInterior(currentZone)
			elseif not inZone and currentZone == zone.Name then
				unloadInterior(zone.Name)
				currentZone = nil
			end
		end
	end
end

while true do
	checkProximity()
	task.wait(checkInterval)
end