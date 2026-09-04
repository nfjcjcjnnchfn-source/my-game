--[[
	NoFlyOnDriveSeat
	Prevents players from sitting on DriveSeats / VehicleSeats while flying (via Kohl's Admin).
	Kohl's Admin sets the player attribute "_KFly" when fly is enabled.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- Kick a player off a seat by breaking the seat weld and boosting them away.
-- We deliberately avoid humanoid:ChangeState and humanoid.Jump because those
-- override Kohl's Admin PlatformStand state and permanently break fly.
local function kickOffSeat(humanoid, character)
	-- Break the seat weld so the player is no longer attached.
	humanoid.Sit = false

	-- Push the player up and away from the seat with a velocity boost.
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local currentVel = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(currentVel.X, 60, currentVel.Z)
	end
end

-- Check if a player is currently flying via Kohl's admin.
local function isFlying(player)
	return player:GetAttribute("_KFly") ~= nil
end

-- Set up seat protection for a single character.
local function setupCharacter(player, character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	-- Detect when the player sits on something.
	humanoid.Seated:Connect(function(isActive, seat)
		if not isActive or not seat then
			return
		end

		-- Only check DriveSeats and VehicleSeats.
		if not (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then
			return
		end

		-- If the player is flying via Kohl's admin, kick them off.
		if isFlying(player) then
			task.spawn(function()
				kickOffSeat(humanoid, character)
				task.wait(0.15)
				kickOffSeat(humanoid, character)
				task.wait(0.15)
				kickOffSeat(humanoid, character)
			end)
		end
	end)
end

-- Handle new players.
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)

	if player.Character then
		setupCharacter(player, player.Character)
	end
end)

-- Handle players already in the game.
for _, player in Players:GetPlayers() do
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)

	if player.Character then
		setupCharacter(player, player.Character)
	end
end
