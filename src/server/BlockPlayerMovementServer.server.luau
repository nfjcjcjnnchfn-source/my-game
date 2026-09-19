local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local BlockPlayerMovementEvent = ReplicatedStorage:WaitForChild("BlockPlayerMovement")

local DEFAULT_WALK_SPEED = 16
local DEFAULT_JUMP_POWER = 50

local blockedPlayers = {}

local function setMovementBlocked(player, block)
    local character = player.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if humanoid then
            if block then
                humanoid.WalkSpeed = 0
                humanoid.JumpPower = 0
                if rootPart then
                    rootPart.Anchored = true
                end
                blockedPlayers[player] = true
            else
                humanoid.WalkSpeed = DEFAULT_WALK_SPEED
                humanoid.JumpPower = DEFAULT_JUMP_POWER
                if rootPart then
                    rootPart.Anchored = false
                end
                blockedPlayers[player] = nil
            end
        end
    end
end

BlockPlayerMovementEvent.OnServerEvent:Connect(function(player, block)
    setMovementBlocked(player, block)
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        task.wait(0.1)
        if blockedPlayers[player] then
            setMovementBlocked(player, true)
        else
            setMovementBlocked(player, false)
        end
    end)
end)

for _, player in Players:GetPlayers() do
    player.CharacterAdded:Connect(function(character)
        task.wait(0.1)
        if blockedPlayers[player] then
            setMovementBlocked(player, true)
        else
            setMovementBlocked(player, false)
        end
    end)
end

