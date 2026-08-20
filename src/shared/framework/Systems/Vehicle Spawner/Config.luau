local module = {
	
	-- || SYSTEM CONFIGURATION || --
	-- .. ENABLE HTTPS REQUESTS & API .. --
	economyConfig = {
		currencySymbol = "$";
		startingMoney = 0; -- < Change the value to the money you want new players to start with >
		visibleLeaderstats = false; -- < Set to 'false' if you wish to make leaderstats invisible >

		leaderstatWalletName = "Wallet"; -- < Name of Wallet leaderstat (changing this will reset saved Wallet data for all players) >
		leaderstatBankName = "Bank"; -- < Name of Bank leaderstat (changing this will reset saved Bank data for all players) >

		datastoreWalletKey = "ProjectMXKey.v1"; -- < Changing this will reset saved Wallet data for all players >
		datastoreBankKey = "ProjectMXKey.v1"; -- < Changing this will reset saved Bank data for all players >
	},
	
	dataConfig = {
		datastoreVehicleKey = "ProjectMXKey.v1" -- < Changing this will reset saved Vehicle data for all players >
	},

	systemConfig = {
		adminConsole = {
			webhook = {
				enabled = false;
				url = "";
			},
			
			commands = { -- < Chat commands to open the Vehicle Admin Console (not case sensitive) >
				"vehicle";
				":vehicle";
				":vehicleConsole";
				"/e vehicleConsole";
			},

			whitelist = { -- < Whitelisted players/groups >
				users = {
					enabled = true; -- < Set to 'false' if you wish to disable the users whitelist >

					whitelisted = { -- < Player username, display name, or ID >
						"playerName"; -- < Example >
						"Player1"; -- < Example >
						"Player2"; -- < Example >
						"diplayName"; -- < Example >
						1935915267, 504200815 ; -- < Example (player id) >
					}
				},

				groups = {
					enabled = false; -- < Set to 'false' if you wish to disable the groups whitelist >

					whitelisted = { -- < [Group Id] = MinRank (unlimited)>
						[13839305] = 255; -- < Example >
						[32011261] = 255; -- < Example >
					}
				},
			},
		}
	},
}

return module