local module = {

	vehicleConfig = {
		price = 0;
		brand = "LANDMARK";
		category = "Trailer";
		
		gamepass = {
			enabled = true; -- < Set to 'true' if you want to make this vehicle pass locked >
			id = 1350929395; -- < Gamepass id >
		},
		
		group = {
			enabled = false; -- < Set to 'true' if you want to make this vehicle group locked >¿
			whitelisted = { -- < [Group_Id] = {allowed ranks} (unlimited)>
				[13839305] = {255, 254, 253, 252, 251, 250}; -- urban group (remove)
				[32011261] = {1}; -- urban group (remove)
				[15001137] = {1}; -- urban group (remove)
			}
		}
	},

	vehicleStats = {
		speed = 0, -- < Scale: 0 to 10 >
		acceleration = 0, -- < Scale: 0 to 10 >
	},

}

return module