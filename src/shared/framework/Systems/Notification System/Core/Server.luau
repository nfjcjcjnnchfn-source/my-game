local main = {}

local config
local framework
local systemConfig

local players
local systemGuis

-- || SYSTEM FUNCTIONS || --

local function onPlayerAdded(player)
	framework.replicateUI(player, systemGuis, "notificationUI")
	framework.notificationEvent(player, `server`, `Player joined`, `{player.Name} has joined.`, 3, `success`)
end

local function onPlayerRemoving(player)
	framework.notificationEvent(player, `server`, `Player left`, `{player.Name} has left.`, 3, `error`)
end

local function onTeamChanged(player)
	framework.notificationEvent(player, `client`, `Team changed`, `Your team has changed to {player.Team.Name}.`, 3, player.TeamColor.Color)
end

local function onDied(player)
	framework.notificationEvent(player, `server`, `Player died`, `{player.Name} has died.`, 3, `error`)
end

-- || FRAMEWORK FUNCTIONS || --

function main.initialize(_framework, system)
	framework = _framework
	config = require(system.Config)
	systemConfig = config.systemConfig
	
	players = framework.useService("Players")
	systemGuis = system.Guis
	
	players.PlayerAdded:Connect(function(player)
		local lastTeam = player.Team
		if systemConfig.notifications.playerJoined then
			onPlayerAdded(player, framework)
		end
		player.CharacterAdded:Connect(function(character)
			player:GetPropertyChangedSignal("Team"):Connect(function()
				if systemConfig.notifications.playerTeamChanged and player.Team ~= lastTeam then
					lastTeam = player.Team
					onTeamChanged(player, framework)
				end
			end)
			
			local humanoid = framework.find(character, "Humanoid", true)
			humanoid.Died:Connect(function()
				if systemConfig.notifications.playerDied then
					onDied(player, framework)
				end
			end)
		end)
	end)
	
	players.PlayerRemoving:Connect(function(player)
		if systemConfig.notifications.playerLeft then
			onPlayerRemoving(player, framework)
		end
	end)
end

function main.initiate()
end

return main