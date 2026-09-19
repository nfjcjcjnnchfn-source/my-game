local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local restartButton = script.Parent

if LocalPlayer then
    if LocalPlayer.Name == "ColshGames" then
        restartButton.Visible = true
    else
        restartButton.Visible = false
    end
else
    -- Fallback or error handling if LocalPlayer is not available immediately
    -- For GUIs in StarterGui, LocalPlayer should be available when the script runs.
    -- However, to be safe, we can hide it by default if LocalPlayer is nil.
    restartButton.Visible = false
    warn("RestartButtonVisibilityController: LocalPlayer not found at script execution time.")
end

