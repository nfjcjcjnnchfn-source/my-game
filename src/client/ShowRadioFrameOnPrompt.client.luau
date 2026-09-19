local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

local function setupPrompt()
    local prompt = Workspace:FindFirstChild("Radio")
    if prompt then
        local proximityPrompt = prompt:FindFirstChildOfClass("ProximityPrompt")
        if proximityPrompt then
            proximityPrompt.Triggered:Connect(function()
                local playerGui = localPlayer:FindFirstChild("PlayerGui")
                if not playerGui then return end

                local screenGui = playerGui:FindFirstChild("Screen1Gui")
                if not screenGui then return end

                local radioFrame = screenGui:FindFirstChild("RadioFrame")
                if radioFrame then
                    radioFrame.Visible = true
                end
            end)
        end
    end
end

setupPrompt()

