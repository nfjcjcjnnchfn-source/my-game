local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local joinPoliceEvent = ReplicatedStorage:WaitForChild("JoinCitizenTeam")

joinPoliceEvent.OnServerEvent:Connect(function(player)
    local policeTeam = nil
    for _, team in Teams:GetChildren() do
        if team.Name == "Citizen" then
            policeTeam = team
            break
        end
    end
    if policeTeam then
        player.Team = policeTeam
    end
end)

