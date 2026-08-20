local module = {

	dealershipConfig = {
		name = "Project MX Truck Dealership"; -- < Dealership name >
		purchaseMethod = "bank"; -- < bank or wallet (not case sensitive) >
		
		teleport = {
			enabled = false -- < Set to 'true' if you wish players to be teleported on vehicle spawn >
		},
		
		colorChange = {
			enabled = true;
			colors = {
				Color3.fromRGB(0, 0, 0);
				Color3.fromRGB(255, 255, 255);
				Color3.fromRGB(170, 0, 0);
				Color3.fromRGB(0, 85, 0);
				Color3.fromRGB(170, 85, 0);
				Color3.fromRGB(0, 0, 255);
				Color3.fromRGB(255, 0, 0);
				Color3.fromRGB(15, 110, 253);
			}
		},
		
		whitelist = {
			enabled = true; -- < Set to 'true' if you wish to enable whitelisted teams 
			teams = { -- < Whitelisted teams that will have access to the dealership >
				"Rider"; -- < Example team >
			}
		}
	},
}

return module