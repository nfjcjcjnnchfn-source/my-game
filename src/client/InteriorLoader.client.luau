local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local checkInterval = 0.5
local currentZone = nil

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
	local interior = ReplicatedStorage.Interiors:FindFirstChild(interiorName)
	if interior then
		local clonedInterior = interior:Clone()
		clonedInterior.Parent = Workspace.LoadedInteriors
		clonedInterior.Name = interiorName
	end
end

local function unloadInterior(interiorName)
	local loadedInterior = Workspace.LoadedInteriors:FindFirstChild(interiorName)
	if loadedInterior then
		loadedInterior:Destroy()
	end
end

local function checkProximity()
	local character = player.Character or player.CharacterAdded:Wait()
	if not character or not character:FindFirstChild("HumanoidRootPart") then return end
	local playerPosition = character.HumanoidRootPart.Position

	for _, zone in ipairs(Workspace.InteriorZones:GetChildren()) do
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

RunService.RenderStepped:Connect(function()
	checkProximity()
end)
