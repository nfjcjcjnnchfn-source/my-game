local Players = game:GetService("Players")

-- When a StarterCharacter is used, the player's avatar head/face is overridden.
-- This script reads the player's saved HumanoidDescription and applies their
-- Dynamic Head (modern 3D head with facial animations), face texture, mood,
-- and face accessories to the StarterCharacter while preserving the custom body.
--
-- IMPORTANT: We use CharacterAppearanceLoaded + a delay to ensure we run AFTER
-- Kohl's Admin's reapplyDescription and ApplyPlayerAppearance, which both fire
-- on CharacterAppearanceLoaded / CharacterAdded and can overwrite the head/face.

local function applyPlayerHead(character, player)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    -- Get the player's saved avatar HumanoidDescription (includes their head, face, etc.)
    local success, playerDesc = pcall(function()
        return Players:GetHumanoidDescriptionFromUserId(player.UserId)
    end)
    if not success or not playerDesc then
        warn("[ApplyPlayerHead] Failed to get HumanoidDescription for", player.Name)
        return
    end

    -- Get the character's current description so we preserve the custom body parts
    local currentDesc = humanoid:GetAppliedDescription()

    -- Override only head-related properties with the player's avatar choices
    currentDesc.Head = playerDesc.Head
    currentDesc.Face = playerDesc.Face
    currentDesc.MoodAnimation = playerDesc.MoodAnimation
    currentDesc.StaticFacialAnimation = playerDesc.StaticFacialAnimation
    currentDesc.FaceAccessory = playerDesc.FaceAccessory
    currentDesc.HairAccessory = playerDesc.HairAccessory
    currentDesc.HatAccessory = playerDesc.HatAccessory

    -- Apply the modified description (this swaps the head mesh, face texture, and accessories
    -- while keeping all other custom body parts from the StarterCharacter)
    local applySuccess, applyError = pcall(function()
        humanoid:ApplyDescriptionAsync(currentDesc, Enum.AssetTypeVerification.AlwaysUse)
    end)

    if not applySuccess then
        warn("[ApplyPlayerHead] ApplyDescriptionAsync failed for", player.Name, ":", applyError)
        -- Fallback: at least update the face decal texture directly
        local head = character:FindFirstChild("Head")
        if head then
            local faceDecal = head:FindFirstChild("face")
            if faceDecal and playerDesc.Face ~= 0 and tostring(playerDesc.Face) ~= "" then
                faceDecal.Texture = "rbxassetid://" .. tostring(playerDesc.Face)
            end
        end
    end
end

local function onCharacterAppearanceLoaded(character, player)
    -- Wait to ensure we run AFTER Kohl's Admin's reapplyDescription (which uses task.defer
    -- on CharacterAppearanceLoaded) and after ApplyPlayerAppearance's web call completes
    task.wait(0.5)
    applyPlayerHead(character, player)
end

local function onPlayerAdded(player)
    player.CharacterAppearanceLoaded:Connect(function(character)
        onCharacterAppearanceLoaded(character, player)
    end)
end

Players.PlayerAdded:Connect(onPlayerAdded)

-- Handle players already in the game
for _, player in Players:GetPlayers() do
    onPlayerAdded(player)
end