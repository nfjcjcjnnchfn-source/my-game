local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local function onCharacterAdded(player, character)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    humanoid.Died:Connect(function()
        -- Only spawn drop if player is in "Police" team
        if player.Team and player.Team.Name == "Police" then
            -- Get death position
            local deathCFrame = character:GetPivot()
            -- Find Drop folder and Part1
            local dropFolder = ServerStorage:FindFirstChild("Drop")
            if dropFolder then
                local part1 = dropFolder:FindFirstChild("Part1")
                if part1 and part1:IsA("Part") then
                    local clone = part1:Clone()
                    clone.CFrame = deathCFrame
                    clone.Parent = workspace
                end
            end
        end
    end)
end

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        onCharacterAdded(player, character)
    end)
end)

-- Attach to existing players
for _, player in Players:GetPlayers() do
    player.CharacterAdded:Connect(function(character)
        onCharacterAdded(player, character)
    end)
end

