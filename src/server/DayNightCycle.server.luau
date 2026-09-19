local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayDayNightSound = ReplicatedStorage:WaitForChild("PlayDayNightSound")

-- Time settings
local dayLength = 600 -- seconds for a full day (10 minutes for demo, adjust as needed)
local startTime = 8 * 60 -- 06:00:00 in minutes
local endTime = 30 + 23 * 60 -- 23:30:00 in minutes
local morningTime = 30 + 6 * 60 -- 06:30:00 in minutes

-- Sound trigger flags
local lastNightSound = false
local lastMorningSound = false

-- Helper to convert TimeOfDay string to minutes
local function timeToMinutes(timeStr)
    local h, m, s = string.match(timeStr, "(%d+):(%d+):(%d+)")
    return tonumber(h) * 60 + tonumber(m) + tonumber(s)/60
end

-- Helper to convert minutes to TimeOfDay string
local function minutesToTime(minutes)
    local h = math.floor(minutes / 60) % 24
    local m = math.floor(minutes % 60)
    local s = math.floor((minutes - math.floor(minutes)) * 60)
    return string.format("%02d:%02d:%02d", h, m, s)
end

local currentMinutes = startTime

while true do
    -- Advance time smoothly
    local delta = 24 * 60 / dayLength -- minutes to advance per second
    currentMinutes = currentMinutes + delta * task.wait()
    if currentMinutes >= 24 * 60 then
        currentMinutes = currentMinutes - 24 * 60
    end
    Lighting.TimeOfDay = minutesToTime(currentMinutes)

    -- Night sound at 23:30:00
    if math.abs(currentMinutes - endTime) < delta then
        if not lastNightSound then
            PlayDayNightSound:FireAllClients("night")
            lastNightSound = true
        end
    else
        lastNightSound = false
    end

    -- Morning sound at 06:30:00
    if math.abs(currentMinutes - morningTime) < delta then
        if not lastMorningSound then
            PlayDayNightSound:FireAllClients("morning")
            lastMorningSound = true
        end
    else
        lastMorningSound = false
    end
end

