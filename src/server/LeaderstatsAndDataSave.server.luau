local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local moneyDataStore = DataStoreService:GetDataStore("PlayerMoneyData")

Players.PlayerAdded:Connect(function(player)
    -- Create leaderstats folder
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player

    -- Create Money value
    local money = Instance.new("IntValue")
    money.Name = "Money"
    money.Parent = leaderstats

    -- Load player's money data
    local success, err = pcall(function()
        local savedMoney = moneyDataStore:GetAsync(player.UserId)
        if savedMoney then
            money.Value = savedMoney
        else
            money.Value = 0 -- Default value if no data found
        end
    end)

    if not success then
        warn("Failed to load money data for player: " .. err)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    -- Save player's money data
    local success, err = pcall(function()
        moneyDataStore:SetAsync(player.UserId, player.leaderstats.Money.Value)
    end)

    if not success then
        warn("Failed to save money data for player: " .. err)
    end
end)

