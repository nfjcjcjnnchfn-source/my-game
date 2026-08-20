local main = {}

local players = game:GetService("Players")
local promptClientHandler = script.promptClientHandler

-- || LIBRARY FUNCTIONS || --

local function onPlayerAdded(player: Player)
	if player:FindFirstChild("PlayerScripts") and not player.PlayerScripts:FindFirstChild("promptClientHandler") then
		promptClientHandler:Clone().Parent = player.PlayerScripts
	end
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize()
	players.PlayerAdded:Connect(function(player)
		onPlayerAdded(player)
	end)

	for _, player in ipairs(players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

function main.initiate()
end

return main