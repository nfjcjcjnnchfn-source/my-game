local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local incrementEvent = ReplicatedStorage:WaitForChild("IncrementLikeCountEvent")
local resetEvent = ReplicatedStorage:WaitForChild("ResetLikeCountEvent")
local updateClientEvent = ReplicatedStorage:WaitForChild("UpdateLikeCountClientEvent")

local likesDataStore = DataStoreService:GetDataStore("GlobalLikesDataStore")
local LIKES_KEY = "GlobalLikeCount"

local currentLikeCount = 0

-- Function to load likes
local function loadLikes()
    local success, result = pcall(function()
        return likesDataStore:GetAsync(LIKES_KEY)
    end)

    if success then
        if result ~= nil then
            currentLikeCount = result
            print("GlobalLikeManager: Successfully loaded like count:", currentLikeCount)
        else
            currentLikeCount = 0 -- Default to 0 if no data found
            print("GlobalLikeManager: No saved like count found, defaulting to 0.")
        end
    else
        warn("GlobalLikeManager: Error loading like count:", result)
        currentLikeCount = 0 -- Default to 0 on error
    end
end

-- Function to save likes
local function saveLikes()
    local success, err = pcall(function()
        likesDataStore:SetAsync(LIKES_KEY, currentLikeCount)
    end)

    if success then
        print("GlobalLikeManager: Successfully saved like count:", currentLikeCount)
    else
        warn("GlobalLikeManager: Error saving like count:", err)
    end
end

-- Load likes when the server starts
loadLikes()

-- Handle increment request
incrementEvent.OnServerEvent:Connect(function(player)
    currentLikeCount = currentLikeCount + 1
    saveLikes()
    updateClientEvent:FireAllClients(currentLikeCount)
    print("GlobalLikeManager: " .. player.Name .. " incremented likes. New count:", currentLikeCount)
end)

-- Handle reset request
resetEvent.OnServerEvent:Connect(function(player)
    currentLikeCount = 0
    saveLikes()
    updateClientEvent:FireAllClients(currentLikeCount)
    print("GlobalLikeManager: " .. player.Name .. " reset likes. Count is now 0.")
end)

-- Send current like count to new players
Players.PlayerAdded:Connect(function(player)
    task.wait(1) -- Give a moment for client scripts to load
    updateClientEvent:FireClient(player, currentLikeCount)
    print("GlobalLikeManager: Sent current like count (" .. currentLikeCount .. ") to new player: " .. player.Name)
end)

-- Save likes when the game is closing (optional, but good practice)
game:BindToClose(function()
    if #Players:GetPlayers() == 0 then -- Only save if this is the last server instance closing (for multi-server games, this might need adjustment or be handled by regular saves)
        saveLikes()
        print("GlobalLikeManager: Game closing, saved final like count.")
    end
end)

