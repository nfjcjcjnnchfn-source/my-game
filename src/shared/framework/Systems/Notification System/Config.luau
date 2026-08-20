local module = {
	
	-- || SYSTEM CONFIGURATION || --
	-- .. ENABLE HTTPS REQUESTS & API .. --
	systemConfig = {
		notifications = {
			playerTeamChanged = true; -- < Set to 'false' to disable on team changed notification (notification will only show on client) >
			playerJoined = false; --  <Set to 'false' to disable on player joined notification (notification will show on server) >
			playerLeft = false; -- < Set to 'false' to disable on player left notification (notification will show on server) >
			playerDied = false; -- < Set to 'false' to disable on player died notification (notification will show on server) >
		},
		
		colors = {
			["error"] = Color3.fromRGB(136, 52, 52);
			["info"] = Color3.fromRGB(165, 165, 165);
			["warning"] = Color3.fromRGB(184, 153, 0);
			["success"] = Color3.fromRGB(99, 176, 108);
		}
	},
}

return module