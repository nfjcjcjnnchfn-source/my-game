 	local _XsvZ61_War_ = game.PlaceId

local ClientDataStorage = {
			["AdminsUsersID"] = {
			3895570696,
		    1402932912
			},

			["BadgeID"] = {
			["StickMan"] = 534540072872725, 
			["GoodLeaderboard"] = 144510381905728,
			["Beast"] = 3515627557472517,   
			["MuscleLeaderboard"] = 1142054788083375,
			["KillStreakLeaderboard"] = 2913787133206757, 
			["RebornLeaderboard"] = 94052416324016, 
			["TimeLeaderboard"] = 2708928823944972, 
			["EvilLeaderboard"] = 1007872948085645,
			["Stage1"] = 608462643647848,
			["Stage2"] = 3450920486193015,
			["Stage3"] = 3541038548836630,
			["Stage4"] = 2238629687656504,
			["Stage5"] = 452686213186255,
			["Stage6"] = 775655622238256,
			["Stage7"] = 4109042846411817,
			["Stage8"] = 1414804581608076,
			["Stage9"] = 3876354061434353,
			["Stage10"] = 2658440537240794,
			["Stage11"] = 3455361255123189,
			["Stage12"] = 3933646577585105,
			["Stage13"] = 2138918284503006,
			["Stage14"] = 2852219799658583,
			["Stage15"] = 3197468099190162,
			["Stage16"] = 1637246670990970,
			["Stage17"] = 1105450184127872,
			["Stage18"] = 4008490376794526, 
			["Stage19"] = 348263659190684,
			["Stage20"] = 3356626353290195,
			["Stage21"] = 2286311446946942,
			["Stage22"] = 3303876334452520,
			["Stage23"] = 118933509318760,
			["Stage24"] = 2163025703117017,
			["Stage25"] = 4182964719991951,
			["Stage26"] = 88068559488824,
			["Stage27"] = 313848100223080,
			["Stage28"] = 3188607134983891,
			["Stage29"] = 2643824925359570,
			["Stage30"] = 3860385678554616,
			["Stage31"] = 908796887577636,
			["Stage32"] = 2482381271438438,
					

				
			};
		}

	if game.PlaceId == _XsvZ61_War_ then
		ClientDataStorage.DevProductId = { 
			["Coin01"] = 3548873203,
			["Coin02"] = 3548873333, 
			["Coin03"] = 3548873422, 
			["Coin04"] = 3548873530, 
			["Coin05"] = 3548873632, 
			["Coin06"] = 3548873719,
		}
		
		ClientDataStorage.DevProductKeys = {
			{ Name = "Coin01", Id = 3548873203 },
			{ Name = "Coin02", Id = 3548873333 },
			{ Name = "Coin03", Id = 3548873422 },
			{ Name = "Coin04", Id = 3548873530 },
			{ Name = "Coin05", Id = 3548873632 },
			{ Name = "Coin06", Id = 3548873719 },
		}
		
		ClientDataStorage.DevProductId2 = { 
			["Token01"] = 3553452082,
			["Token02"] = 3553452345, 
			["Token03"] = 3553452522, 
			["Token04"] = 3553452686, 
			["Token05"] = 3553452897, 
			["Token06"] = 3553453091,
		}
		
		ClientDataStorage.TokenKeys = {
			["Token01"] = 29,
			["Token02"] = 59,
			["Token03"] = 99,
			["Token04"] = 199,
			["Token05"] = 399,
			["Token06"] = 799,
		}

		ClientDataStorage.GamePass = { 
			["DoubleStrength"] = { 
				Name = "DoubleStrength",
				Id = 1341949789,
				GiftProductId = 3569949375,
				GoldPrice = 899,
			},
			
		["DoubleFame"] = {
			Name = "DoubleFame",
			Id = 1651449809,
			GiftProductId = nil,
			GoldPrice = 1299,
		},

		["FameProtection"] = {
			Name = "FameProtection",
			Id = 1906410579,
			GiftProductId = nil,
			GoldPrice = 1999,
		},

		["Hunter"] = {
			Name = "Hunter",
			Id = 1908840506,
			GiftProductId = nil,
			GoldPrice = 899,
		},

			["DoubleDamage"] = { 
				Name = "DoubleDamage",
				Id = 1340487661,
			GiftProductId = 3569949696,
			GoldPrice = 899,
			},

			["DoubleCoin"] = {
				Name = "DoubleCoin",
				Id = 1337882897,
			GiftProductId = 3569949299,
			GoldPrice = 899,
			},

			["DoubleHealth"] = {
				Name = "DoubleHealth",
				Id = 1342751308,
			GiftProductId = 3569949646,
			GoldPrice = 899,
			}, 

			["RapidLifter"] = {  
				Name = "RapidLifter",
				Id = 1899955427,
				GiftProductId = 3569949931,
			},

			["Venom"] = {  
				Name = "Venom",
				Id = 1672433115,
				GiftProductId = 3569949587,
			},
			
			["Ghost"] = {  
				Name = "Ghost",
				IsDevProduct = true,
				Id = 3534392934,
				GiftProductId = nil,
			},
			
			["FastLifter"] = {  
				Name = "FastLifter",
				Id = 1339652078,
			GiftProductId = 3569949203,
			GoldPrice = 899,
			},

			["FastRunner"] = {   
				Name = "FastRunner",
				Id = 1338608536,
			GiftProductId = 3569949836,
			GoldPrice = 899,
			},

			["InfiniteSize"] = { 
				Name = "InfiniteSize",
				Id = 1672433115,
			GiftProductId = nil,
			GoldPrice = 1999,
			},

			["VIP"] = {  
				Name = "VIP",
				Id = 1338410447,
			GiftProductId = 3569950941,
			GoldPrice = 899,
			},

			["ConcealPower"] = { 
				Name = "ConcealPower",
				Id = 1337904815,
				GiftProductId = 3569949464,
			},
		}
	end
	ClientDataStorage.TimeMultiplier = {
		300,
		900,
		9000,
		21600,
		64800,
		302400
	}
	ClientDataStorage.CharDefault = {
		["HP"] = ((2500*0.025)/2.5)*5,
		["WalkSpeed"] = 16,
		["CPP"] = PhysicalProperties.new(100, 0.3, 0.5, 1, 1) 
	}

	ClientDataStorage.Reborns = {
		[0] = {
			["MuscleBoost"] = 1;
			["CoinBoost"] = 1;
			["Price"] = 0;
			["Stage"] = 0;
			["PointsGiven"] = 0;
			["ResetsToStage"] = 0
		},
		[1] = {
			["MuscleBoost"] = 2;
			["CoinBoost"] = 1;
			["Price"] = 3e12;
			["Stage"] = 4;
			["BadgeId"] = 1767892809164628,
			["PointsGiven"] = 1;
			["ResetsToStage"] = 1
		},
		[2] = {
			["MuscleBoost"] = 2;
			["CoinBoost"] = 2;
			["Price"] = 200e15;
			["Stage"] = 7;
			["BadgeId"] = 1143629319579839,
			["PointsGiven"] = 2;
			["ResetsToStage"] = 2
		},
		[3] = {
			["MuscleBoost"] = 3;
			["CoinBoost"] = 3;
			["Price"] = 299e18;
			["Stage"] = 9;
			["BadgeId"] = 1143629319579839,
			["PointsGiven"] = 2;
			["ResetsToStage"] = 3
		},
		[4] = {
			["MuscleBoost"] = 5;
			["CoinBoost"] = 5;
			["Price"] = 15.5e24;
			["Stage"] = 11;
			["BadgeId"] = 1143629319579839,
			["PointsGiven"] = 3;
			["ResetsToStage"] = 4
	},
	[5] = {
		["MuscleBoost"] = 7;
		["CoinBoost"] = 7;
		["Price"] = 500e32;
		["Stage"] = 15;
		["BadgeId"] = 550868172718601,
		["PointsGiven"] = 4;
		["ResetsToStage"] = 5
	},
	[6] = {
		["MuscleBoost"] = 9;
		["CoinBoost"] = 9;
		["Price"] = 4.99e49;
		["Stage"] = 19;
		["BadgeId"] = 1143629319579839,
		["PointsGiven"] = 5;
		["ResetsToStage"] = 6
	},
	[7] = {
		["MuscleBoost"] = 12;
		["CoinBoost"] = 12;
		["Price"] = 516e62;
		["Stage"] = 25;
		["BadgeId"] = 1143629319579839,
		["PointsGiven"] = 5;
		["ResetsToStage"] = 7
	},
	[8] = {
		["MuscleBoost"] = 15;
		["CoinBoost"] = 15;
		["Price"] = 4900e66;
		["Stage"] = 25;
		["BadgeId"] = 1143629319579839,
		["PointsGiven"] = 5;
		["ResetsToStage"] = 8
	},
	[9] = {
		["MuscleBoost"] = 20;
		["CoinBoost"] = 20;
		["Price"] = 49900e66;
		["Stage"] = 25;
		["BadgeId"] = 1143629319579839,
		["PointsGiven"] = 5;
		["ResetsToStage"] = 8
	},
	[10] = {
		["MuscleBoost"] = 25;
		["CoinBoost"] = 25;
		["Price"] = 499000e66;
		["Stage"] = 25;
		["BadgeId"] = 3758172401117981,
		["PointsGiven"] = 5;
		["ResetsToStage"] = 8
	}
	}

	ClientDataStorage.SuperRebirths = {
		[0] = {
			["MuscleBoost"] = 1;
			["CoinBoost"] = 1;
			["Price"] = 0;
			["Stage"] = 0;
		};
		[1] = {
			["MuscleBoost"] = 5;
			["CoinBoost"] = 5;
			["Price"] = 1e48;
			["Stage"] = 19;
		};
		[2] = {
			["MuscleBoost"] = 10;
			["CoinBoost"] = 10;
			["Price"] = 1e51;
			["Stage"] = 30;
		};
		[3] = {
			["MuscleBoost"] = 15;
			["CoinBoost"] = 15;
			["Price"] = 1e54;
			["Stage"] = 30;
		};
		[4] = {
			["MuscleBoost"] = 20;
			["CoinBoost"] = 20;
			["Price"] = 1e57;
			["Stage"] = 30;
		};
		[5] = {
			["MuscleBoost"] = 25;
			["CoinBoost"] = 25;
			["Price"] = 1e60;
			["Stage"] = 30;
		};
	}

	ClientDataStorage.Income_Item = {
		{
			["Name"] = "Pencil",
			["MuscleGain"] = 1,
			["Price"] = 0,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Stick",
			["MuscleGain"] = 2,
			["Price"] = 15,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mouse",
			["MuscleGain"] = 3,
			["Price"] = 45,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Water",
			["MuscleGain"] = 5,
			["Price"] = 90,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Soccer Ball",
			["MuscleGain"] = 7,
			["Price"] = 187.5,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Bottle",
			["MuscleGain"] = 10,
			["Price"] = 315,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Textbook",
			["MuscleGain"] = 16,
			["Price"] = 600,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Bucket",
			["MuscleGain"] = 24,
			["Price"] = 1200,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Wood",
			["MuscleGain"] = 33,
			["Price"] = 2150,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Guitar",
			["MuscleGain"] = 44,
			["Price"] = 3475,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Dumbbell",
			["MuscleGain"] = 55,
			["Price"] = "399 R$",
			["MuscleBounce"] = 1,
			["VipItem"] = true
		},
		{
			["Name"] = "Chair",
			["MuscleGain"] = 62,
			["Price"] = 5275,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Cart",
			["MuscleGain"] = 85,
			["Price"] = 8375,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "TV",
			["MuscleGain"] = 110,
			["Price"] = 12750,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Bicycle",
			["MuscleGain"] = 140,
			["Price"] = 19800,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Desk",
			["MuscleGain"] = 185,
			["Price"] = 29250,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Bed",
			["MuscleGain"] = 280,
			["Price"] = 44250,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Log",
			["MuscleGain"] = 370,
			["Price"] = 75500,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Canoe",
			["MuscleGain"] = 555,
			["Price"] = 111000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Tyre",
			["MuscleGain"] = 790,
			["Price"] = 208000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Refrigerator",
			["MuscleGain"] = 1010,
			["Price"] = 355000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Drum",
			["MuscleGain"] = 1550,
			["Price"] = 1212500,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Hydrant",
			["MuscleGain"] = 2240,
			["Price"] = 2325000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Piano",
			["MuscleGain"] = 4090,
			["Price"] = 4025000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Motorcycle",
			["MuscleGain"] = 6300,
			["Price"] = 9800000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Safe",
			["MuscleGain"] = 8450,
			["Price"] = 18900000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Flag",
			["MuscleGain"] = 10000,
			["Price"] = 30250000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "ATM",
			["MuscleGain"] = 16100,
			["Price"] = 105000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "RX-7",
			["MuscleGain"] = 25200,
			["Price"] = 193250000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "EVO",
			["MuscleGain"] = 36300,
			["Price"] = 340000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "G-Class",
			["MuscleGain"] = 49400,
			["Price"] = 570000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Van",
			["MuscleGain"] = 69500,
			["Price"] = 887500000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Tree",
			["MuscleGain"] = 95600,
			["Price"] = 5350000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Container",
			["MuscleGain"] = 142700,
			["Price"] = 8175000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Sailboat",
			["MuscleGain"] = 191800,
			["Price"] = 13400000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Bus",
			["MuscleGain"] = 260900,
			["Price"] = 19675000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Truck",
			["MuscleGain"] = 341000,
			["Price"] = 29000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Windmill",
			["MuscleGain"] = 465000,
			["Price"] = 212500000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Jet",
			["MuscleGain"] = 623000,
			["Price"] = 310000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Tank",
			["MuscleGain"] = 794000,
			["Price"] = 442500000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Transport Helicopter",
			["MuscleGain"] = 1000000,
			["Price"] = 600000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Battleship",
			["MuscleGain"] = 1310000,
			["Price"] = 9390000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Spaceship",
			["MuscleGain"] = 1700000,
			["Price"] = 14240000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Speaker",
			["MuscleGain"] = 2210000,
			["Price"] = 19200000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Anchor",
			["MuscleGain"] = 2880000,
			["Price"] = 26900000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Old House",
			["MuscleGain"] = 3740000,
			["Price"] = 34800000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Building",
			["MuscleGain"] = 4860000,
			["Price"] = 333000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Toxic Tank",
			["MuscleGain"] = 6320000,
			["Price"] = 415000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Rocket",
			["MuscleGain"] = 8220000,
			["Price"] = 555000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Castle",
			["MuscleGain"] = 10700000,
			["Price"] = 721000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Torpedo",
			["MuscleGain"] = 13900000,
			["Price"] = 1025000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Signal Tower",
			["MuscleGain"] = 18000000,
			["Price"] = 10550000000000000,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Stone Altar",
			["MuscleGain"] = 23400000,
			["Price"] = 1.43e16,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "UFO",
			["MuscleGain"] = 30000000,
			["Price"] = 1.96e16,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Ancient Place",
			["MuscleGain"] = 40000000,
			["Price"] = 2.79e16,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Pyramid",
			["MuscleGain"] = 51500000,
			["Price"] = 4.13e16,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Canyon Mt.",
			["MuscleGain"] = 66000000,
			["Price"] = 4.71e17,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mountain",
			["MuscleGain"] = 88000000,
			["Price"] = 6.8e17,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Volcano",
			["MuscleGain"] = 110000000,
			["Price"] = 1e18,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mt. Fuji",
			["MuscleGain"] = 150000000,
			["Price"] = 1.38e18,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Meteorite",
			["MuscleGain"] = 191000000,
			["Price"] = 2.06e18,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Moon",
			["MuscleGain"] = 250000000,
			["Price"] = 3.69e19,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mercury",
			["MuscleGain"] = 323000000,
			["Price"] = 5.55e19,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mars",
			["MuscleGain"] = 420000000,
			["Price"] = 8.44e19,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Saturn",
			["MuscleGain"] = 550000000,
			["Price"] = 1.25e20,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Jupiter",
			["MuscleGain"] = 718000000,
			["Price"] = 1.99e20,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Super Saturn",
			["MuscleGain"] = 1770000000,
			["Price"] = 3.7e21,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Sedna Bar",
			["MuscleGain"] = 4150000000,
			["Price"] = 1.02e22,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Sun",
			["MuscleGain"] = 9990000000,
			["Price"] = 2.68e22,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mini Galaxy",
			["MuscleGain"] = 23900000000,
			["Price"] = 1.42e24,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Earth Bar",
			["MuscleGain"] = 57000000000,
			["Price"] = 3.71e24,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Black Hole",
			["MuscleGain"] = 139000000000,
			["Price"] = 9.55e24,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Four Dimensions",
			["MuscleGain"] = 329000000000,
			["Price"] = 6.26e26,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Sun Bar",
			["MuscleGain"] = 790000000000,
			["Price"] = 1.59e27,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Holy Star",
			["MuscleGain"] = 1890000000000,
			["Price"] = 4.05e27,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Meteoroids Ring",
			["MuscleGain"] = 4550000000000,
			["Price"] = 3.11e29,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Meteor Bar",
			["MuscleGain"] = 11000000000000,
			["Price"] = 7.99e29,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Water Sphere",
			["MuscleGain"] = 26200000000000,
			["Price"] = 2.02e30,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Super Meteorite",
			["MuscleGain"] = 62900000000000,
			["Price"] = 1.79e32,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Cross Stars",
			["MuscleGain"] = 150000000000000,
			["Price"] = 4.55e32,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Fiery Star",
			["MuscleGain"] = 362000000000000,
			["Price"] = 1.05e33,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Super Venus",
			["MuscleGain"] = 855000000000000,
			["Price"] = 2.3e35,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Atomic Suns",
			["MuscleGain"] = 2080000000000000,
			["Price"] = 4.86e35,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Lightning Cube",
			["MuscleGain"] = 5000000000000000,
			["Price"] = 14.1e35,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Atmosphere",
			["MuscleGain"] = 1.2e16,
			["Price"] = 248.22e37,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Five Dimensions",
			["MuscleGain"] = 2.88e16,
			["Price"] = 48.4e38,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Space Stone",
			["MuscleGain"] = 6.99e16,
			["Price"] = 188e38,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Universe",
			["MuscleGain"] = 1.66e17,
			["Price"] = 469.9e40,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mind Stone",
			["MuscleGain"] = 3.99e17,
			["Price"] = 119.9e41,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Reality Stone",
			["MuscleGain"] = 9.55e17,
			["Price"] = 301.1e41,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Soul Stone",
			["MuscleGain"] = 2.29e18,
			["Price"] = 743.6e44,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Time Stone",
			["MuscleGain"] = 5.5e18,
			["Price"] = 165.2e45,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Power Stone",
			["MuscleGain"] = 1.32e19,
			["Price"] = 416e46,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Cosmo Bar",
			["MuscleGain"] = 3.15e19,
			["Price"] = 820.2e46,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Galaxy Bar",
			["MuscleGain"] = 7.55e19,
			["Price"] = 222.22e47,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Universe Bar",
			["MuscleGain"] = 9.99e20,
			["Price"] = 100.1e48,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Sharkupiter",
			["MuscleGain"] = 2.55e21,
			["Price"] = 349.99e50,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Giftune",
			["MuscleGain"] = 6.15e21,
			["Price"] = 70.11e51,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Aurora Way",
			["MuscleGain"] = 1.45e22,
			["Price"] = 245.55e51,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Eternity",
			["MuscleGain"] = 3.55e22,
			["Price"] = 452.22e53,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Cashensione",
			["MuscleGain"] = 7.95e22,
			["Price"] = 119.99e54,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Past",
			["MuscleGain"] = 1.99e23,
			["Price"] = 286.66e54,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Future",
			["MuscleGain"] = 4.55e23,
			["Price"] = 568.44e56,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Infection",
			["MuscleGain"] = 1.11e24,
			["Price"] = 1423.44e56,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Mutation",
			["MuscleGain"] = 2.99e24,
			["Price"] = 3020.11e56,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 1st Class",
			["MuscleGain"] = 6.66e24,
			["Price"] = 500e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 2nd Class",
			["MuscleGain"] = 1.55e25,
			["Price"] = 1499e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 3rd Class",
			["MuscleGain"] = 3.69e25,
			["Price"] = 3499e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 4th Class",
			["MuscleGain"] = 8.99e25,
			["Price"] = 299990e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 5th Class",
			["MuscleGain"] = 2.32e26,
			["Price"] = 999990e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 6th Class",
			["MuscleGain"] = 5.15e26,
			["Price"] = 2499990e59,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 7th Class",
			["MuscleGain"] = 1.25e27,
			["Price"] = 123e65,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 8th Class",
			["MuscleGain"] = 2.99e27,
			["Price"] = 399e65,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Godly 9th Class",
			["MuscleGain"] = 9.99e27,
			["Price"] = 1999e65,
			["MuscleBounce"] = 1
		},
		--[[{
			["Name"] = "1ST SUPER CLASS",
			["MuscleGain"] = 5.55e28,
			["Price"] = 3.35e69,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "2ND SUPER CLASS",
			["MuscleGain"] = 3e29,
			["Price"] = 2.12e70,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "3RD SUPER CLASS",
			["MuscleGain"] = 1.66e30,
			["Price"] = 1.29e71,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "4TH SUPER CLASS",
			["MuscleGain"] = 9.15e30,
			["Price"] = 7.99e71,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "5TH SUPER CLASS",
			["MuscleGain"] = 5e31,
			["Price"] = 5.25e72,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "6TH SUPER CLASS",
			["MuscleGain"] = 2.77e32,
			["Price"] = 3.35e73,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "7TH SUPER CLASS",
			["MuscleGain"] = 1.55e33,
			["Price"] = 1.15e78,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "8TH SUPER CLASS",
			["MuscleGain"] = 8.33e33,
			["Price"] = 7.2e78,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "9TH SUPER CLASS",
			["MuscleGain"] = 4.6e34,
			["Price"] = 4.3e79,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "10TH SUPER CLASS",
			["MuscleGain"] = 2.55e35,
			["Price"] = 2.65e80,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "11TH SUPER CLASS",
			["MuscleGain"] = 1.39e36,
			["Price"] = 1.59e81,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "1ST ULTIMATE CLASS",
			["MuscleGain"] = 7.65e36,
			["Price"] = 9.33e81,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "2ND ULTIMATE CLASS",
			["MuscleGain"] = 4.2e37,
			["Price"] = 3.65e87,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "3RD ULTIMATE CLASS",
			["MuscleGain"] = 2.33e38,
			["Price"] = 2.16e88,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "4TH ULTIMATE CLASS",
			["MuscleGain"] = 1.25e39,
			["Price"] = 1.29e89,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "5TH ULTIMATE CLASS",
			["MuscleGain"] = 7e39,
			["Price"] = 7.33e89,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "6TH ULTIMATE CLASS",
			["MuscleGain"] = 3.85e40,
			["Price"] = 4.33e90,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "7TH ULTIMATE CLASS",
			["MuscleGain"] = 2.22e41,
			["Price"] = 2.55e91,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "8TH ULTIMATE CLASS",
			["MuscleGain"] = 1.15e42,
			["Price"] = 7.66e97,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "9TH ULTIMATE CLASS",
			["MuscleGain"] = 6.42e42,
			["Price"] = 4.25e98,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "1ST SUPREME CLASS",
			["MuscleGain"] = 3.55e43,
			["Price"] = 2.55e99,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "2ND SUPREME CLASS",
			["MuscleGain"] = 1.99e44,
			["Price"] = 1.5e100,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "3RD SUPREME CLASS",
			["MuscleGain"] = 1.11e45,
			["Price"] = 8.95e100,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "4TH SUPREME CLASS",
			["MuscleGain"] = 5.88e45,
			["Price"] = 5.25e101,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "5TH SUPREME CLASS",
			["MuscleGain"] = 3.22e46,
			["Price"] = 1.69e109,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "6TH SUPREME CLASS",
			["MuscleGain"] = 1.77e47,
			["Price"] = 1e110,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "7TH SUPREME CLASS",
			["MuscleGain"] = 9.75e47,
			["Price"] = 5.95e110,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "8TH SUPREME CLASS",
			["MuscleGain"] = 5.35e48,
			["Price"] = 3.75e111,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "9TH SUPREME CLASS",
			["MuscleGain"] = 2.95e49,
			["Price"] = 2.3e112,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "ULTIMATE SUPREME CLASS",
			["MuscleGain"] = 1.99e50,
			["Price"] = 1.55e113,
			["MuscleBounce"] = 1

		},
		{
			["Name"] = "Layer DxD First Class", --Stage 31 start
			["MuscleGain"] = 1.06e51,
			["Price"] = 5.785e118,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Layer DxD Second Class",
			["MuscleGain"] = 5.8e51,
			["Price"] = 3.17e119,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Layer DxD Third Class",
			["MuscleGain"] = 3.325e52,
			["Price"] = 1.77e120,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "Layer DxD Fourth Class",
			["MuscleGain"] = 1.818e53,
			["Price"] = 1.03e121,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "Layer DxD Fifth Class",
			["MuscleGain"] = 1.013e54,
			["Price"] = 5.69e121,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "Layer DxD Sixth Class",
			["MuscleGain"] = 5.92e54,
			["Price"] = 3.215e122,
			["MuscleBounce"] = 1
		 },
		 {
			["Name"] = "Layer DxD Seventh Class", --Stage 32
			["MuscleGain"] = 3.33e55,
			["Price"] = 1.26e129,
			["MuscleBounce"] = 1
	    },
		{
			["Name"] = "Layer DxD Eighth Class",
			["MuscleGain"] = 1.883e56,
			["Price"] = 7.19e129,
			["MuscleBounce"] = 1
		},
		{
			["Name"] = "HYPERWEIGHT 1TH CLASS",
			["MuscleGain"] = 1.055e57,
			["Price"] = 4.105e130,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 2ND CLASS",
			["MuscleGain"] = 6.675e57,
			["Price"] = 2.308e131,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 3RD CLASS",
			["MuscleGain"] = 4.28e58,
			["Price"] = 1.485e132,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 4TH CLASS",
			["MuscleGain"] = 2.75e59,
			["Price"] = 9.75e132,
			["MuscleBounce"] = 1

		},
		{
	        ["Name"] = "HYPERWEIGHT 5TH CLASS",
			["MuscleGain"] = 1.81e60,
			["Price"] = 4.47e139,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 6TH CLASS",
			["MuscleGain"] = 1.17e61,
			["Price"] = 2.99e140,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 7TH CLASS",
			["MuscleGain"] = 7.45e61,
			["Price"] = 1.96e141,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 8TH CLASS",
			["MuscleGain"] = 4.8e62,
			["Price"] = 1.28e142,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "HYPERWEIGHT 9TH CLASS",
			["MuscleGain"] = 3.1e63,
			["Price"] = 8.42e142,
			["MuscleBounce"] = 1
			},
		{
			["Name"] = "UNIMAGINABLE BAR",
			["MuscleGain"] = 2.025e64,
			["Price"] = 5.5e143,
			["MuscleBounce"] = 1
			
		 }]]
	}
	ClientDataStorage.Bag_Item = {
		{
			["Name"] = "Kid",
			["Capacity"] = 30,
			["Price"] = 0,
			["Image"] = "rbxassetid://3238473122"
		},
		{
			["Name"] = "Adult",
			["Capacity"] = 100,
			["Price"] = 15,
			["Image"] = "rbxassetid://3240212390"
		},
		{
			["Name"] = "Donkey",
			["Capacity"] = 300,
			["Price"] = 25,
			["Image"] = "rbxassetid://3240204883"
		},
		{
			["Name"] = "Horse",
			["Capacity"] = 1000,
			["Price"] = 75,
			["Image"] = "rbxassetid://3240223303"
		},
		{
			["Name"] = "Crocodile",
			["Capacity"] = 2000,
			["Price"] = 162.5,
			["Image"] = "rbxassetid://3240296863"
		},
		{
			["Name"] = "Zebra",
			["Capacity"] = 5000,
			["Price"] = 375,
			["Image"] = "rbxassetid://3246528224"
		},
		{
			["Name"] = "Tiger",
			["Capacity"] = 10000,
			["Price"] = 800,
			["Image"] = "rbxassetid://3246535637"
		},
		{
			["Name"] = "Lion",
			["Capacity"] = 20000,
			["Price"] = "199 R$",
			["Image"] = "rbxassetid://3246540597",
			["VipItem"] = true
		},
		{
			["Name"] = "Ostrich",
			["Capacity"] = 25000,
			["Price"] = 2125,
			["Image"] = "rbxassetid://3246545802"
		},
		{
			["Name"] = "Giraffe",
			["Capacity"] = 35000,
			["Price"] = 3000,
			["Image"] = "rbxassetid://3246556911"
		},
		{
			["Name"] = "Bear",
			["Capacity"] = 50000,
			["Price"] = 4250,
			["Image"] = "rbxassetid://3246561869"
		},
		{
			["Name"] = "Rino",
			["Capacity"] = 150000,
			["Price"] = 12500,
			["Image"] = "rbxassetid://3246576530"
		},
		{
			["Name"] = "Great Shark",
			["Capacity"] = 400000,
			["Price"] = 32500,
			["Image"] = "rbxassetid://3246583032"
		},
		{
			["Name"] = "Elephant",
			["Capacity"] = 1000000,
			["Price"] = 82500,
			["Image"] = "rbxassetid://3246776575"
		},
		{
			["Name"] = "T. Rex",
			["Capacity"] = 2500000,
			["Price"] = 200000,
			["Image"] = "rbxassetid://3246793505"
		},
		{
			["Name"] = "Hydra",
			["Capacity"] = 5000000,
			["Price"] = 350000,
			["Image"] = "rbxassetid://3246800625"
		},
		{
			["Name"] = "Minotaur",
			["Capacity"] = 20000000,
			["Price"] = 1750000,
			["Image"] = "rbxassetid://3246812229"
		},
		{
			["Name"] = "Cyclops",
			["Capacity"] = 60000000,
			["Price"] = 5000000,
			["Image"] = "rbxassetid://3246897779"
		},
		{
			["Name"] = "Chimera",
			["Capacity"] = 300000000,
			["Price"] = 25000000,
			["Image"] = "rbxassetid://3246909148"
		},
		{
			["Name"] = "Typhon",
			["Capacity"] = 1000000000,
			["Price"] = 437500000,
			["Image"] = "rbxassetid://3246939952"
		},
		{
			["Name"] = "King Kong",
			["Capacity"] = 9000000000,
			["Price"] = 750000000,
			["Image"] = "rbxassetid://3246955237"
		},
		{
			["Name"] = "Livyatan",
			["Capacity"] = 20000000000,
			["Price"] = 1625000000,
			["Image"] = "rbxassetid://3246966687"
		},
		{
			["Name"] = "Mosasaurus",
			["Capacity"] = 50000000000,
			["Price"] = 4000000000,
			["Image"] = "rbxassetid://3246973861"
		},
		{
			["Name"] = "Megalodon",
			["Capacity"] = 400000000000,
			["Price"] = 30000000000,
			["Image"] = "rbxassetid://3246985270"
		},
		{
			["Name"] = "Blue Whale",
			["Capacity"] = 500000000000,
			["Price"] = 37500000000,
			["Image"] = "rbxassetid://3247003311"
		},
		{
			["Name"] = "Kraken",
			["Capacity"] = 1000000000000,
			["Price"] = 87500000000,
			["Image"] = "rbxassetid://3247011991"
		},
		{
			["Name"] = "Leviathan",
			["Capacity"] = 5555555555555,
			["Price"] = 500000000000,
			["Image"] = "rbxassetid://3247019692"
		},
		{
			["Name"] = "Dirt",
			["Capacity"] = 37700000000000,
			["Price"] = 7060000000000,
			["Image"] = "rbxassetid://3819508512"
		},
		{
			["Name"] = "Ice",
			["Capacity"] = 67500000000000,
			["Price"] = 15900000000000,
			["Image"] = "rbxassetid://3819509121"
		},
		{
			["Name"] = "Sand",
			["Capacity"] = 121000000000000,
			["Price"] = 33600000000000,
			["Image"] = "rbxassetid://3819509538"
		},
		{
			["Name"] = "Grass",
			["Capacity"] = 1050000000000000,
			["Price"] = 315000000000000,
			["Image"] = "rbxassetid://3819510089"
		},
		{
			["Name"] = "Aqua",
			["Capacity"] = 1950000000000000,
			["Price"] = 621000000000000,
			["Image"] = "rbxassetid://3819510532"
		},
		{
			["Name"] = "Cloud",
			["Capacity"] = 3600000000000000,
			["Price"] = 1200000000000000,
			["Image"] = "rbxassetid://3819511011"
		},
		{
			["Name"] = "Liquid",
			["Capacity"] = 3.2e16,
			["Price"] = 1.23e16,
			["Image"] = "rbxassetid://3939495177"
		},
		{
			["Name"] = "Manganese",
			["Capacity"] = 5.75e16,
			["Price"] = 2.5e16,
			["Image"] = "rbxassetid://3939495899"
		},
		{
			["Name"] = "Cobalt",
			["Capacity"] = 1.05e17,
			["Price"] = 4.9e16,
			["Image"] = "rbxassetid://3939496551"
		},
		{
			["Name"] = "Kryptonite",
			["Capacity"] = 1.2e18,
			["Price"] = 6e17,
			["Image"] = "rbxassetid://3939497304"
		},
		{
			["Name"] = "Air",
			["Capacity"] = 2.15e18,
			["Price"] = 1.1e18,
			["Image"] = "rbxassetid://3939498065"
		},
		{
			["Name"] = "Energy",
			["Capacity"] = 4.15e18,
			["Price"] = 2.19e18,
			["Image"] = "rbxassetid://3939500030"
		},
		{
			["Name"] = "Light",
			["Capacity"] = 7.5e19,
			["Price"] = 4e19,
			["Image"] = "rbxassetid://3939500959"
		},
		{
			["Name"] = "Quantum",
			["Capacity"] = 1.33e20,
			["Price"] = 7.22e19,
			["Image"] = "rbxassetid://3939501660"
		},
		{
			["Name"] = "Dark Matter",
			["Capacity"] = 9.99e20,
			["Price"] = 2.55e20,
			["Image"] = "rbxassetid://3939502991"
		},
		{
			["Name"] = "Star",
			["Capacity"] = 1e24,
			["Price"] = 9e21,
			["Image"] = "rbxassetid://5702429145"
		},
		{
			["Name"] = "Solar System",
			["Capacity"] = 3.55e26,
			["Price"] = 2.78e24,
			["Image"] = "rbxassetid://5702429796"
		},
		{
			["Name"] = "Sombrero",
			["Capacity"] = 1.45e29,
			["Price"] = 1.05e27,
			["Image"] = "rbxassetid://5702430407"
		},
		{
			["Name"] = "Milky Way",
			["Capacity"] = 7.17e31,
			["Price"] = 5.29e29,
			["Image"] = "rbxassetid://5702431022"
		},
		{
			["Name"] = "Magellana",
			["Capacity"] = 3.93e34,
			["Price"] = 3.02e32,
			["Image"] = "rbxassetid://5702431642"
		},
		{
			["Name"] = "Andromeda",
			["Capacity"] = 2.55e37,
			["Price"] = 1.85e35,
			["Image"] = "rbxassetid://5702432343"
		},
		{
			["Name"] = "Triangulum",
			["Capacity"] = 1.79e40,
			["Price"] = 1.35e38,
			["Image"] = "rbxassetid://5702432870"
		},
		{
			["Name"] = "IC 1101",
			["Capacity"] = 1.77e44,
			["Price"] = 1.49e41,
			["Image"] = "rbxassetid://5702433415"
		},
		{
			["Name"] = "Universe",
			["Capacity"] = 9.99e47,
			["Price"] = 2.55e47,
			["Image"] = "rbxassetid://5702433983"
		},
		{
			["Name"] = "First Layer DxD",
			["Capacity"] = 6.99e51,
			["Price"] = 10.11e50,
			["Image"] = "rbxassetid://6109424893"
		},
		{
			["Name"] = "Second Layer DxD",
			["Capacity"] = 4.77e56,
			["Price"] = 4.95e51,
			["Image"] = "rbxassetid://6109451442"
		},
		{
			["Name"] = "Third Layer DxD",
			["Capacity"] = 3.61e59,
			["Price"] = 6.59e56,
			["Image"] = "rbxassetid://6109451810"
		},
		{
			["Name"] = "Fourth Layer DxD",
			["Capacity"] = 2.22e62,
			["Price"] = 5.42e59,
			["Image"] = "rbxassetid://6109450198"
		},
		{
			["Name"] = "Fifth Layer DxD",
			["Capacity"] = 1.77e66,
			["Price"] = 4.63e62,
			["Image"] = "rbxassetid://6109450973"
		},
		{
			["Name"] = "Sixth Layer DxD",
			["Capacity"] = 2.59e69,
			["Price"] = 3.33e65,
			["Image"] = "rbxassetid://6109424530"
		},
		--[[{
			["Name"] = "7th Layer DxD",
			["Capacity"] = 2.99e69,
			["Price"] = 9.33e69,
			["Image"] = "rbxassetid://8363342172"
		},
		{
			["Name"] = "8th Layer DxD",
			["Capacity"] = 8.77e70,
			["Price"] = 5.75e70,
			["Image"] = "rbxassetid://8363341230"
		},
		{
			["Name"] = "9th Layer DxD",
			["Capacity"] = 2.65e72,
			["Price"] = 1.99e72,
			["Image"] = "rbxassetid://8363343011"
		},
		{
			["Name"] = "10th Layer DxD",
			["Capacity"] = 4.3e77,
			["Price"] = 2e78,
			["Image"] = "rbxassetid://8363343716"
		},
		{
			["Name"] = "11th Layer DxD",
			["Capacity"] = 1.33e79,
			["Price"] = 1.19e79,
			["Image"] = "rbxassetid://8365173391"
		},
		{
			["Name"] = "12th Layer DxD",
			["Capacity"] = 3.95e80,
			["Price"] = 3.95e80,
			["Image"] = "rbxassetid://8363339330"
		},
		{
			["Name"] = "13th Layer DxD",
			["Capacity"] = 8e86,
			["Price"] = 4.69e87,
			["Image"] = "rbxassetid://8363333662"
		},
		{
			["Name"] = "14th Layer DxD",
			["Capacity"] = 2.4e88,
			["Price"] = 2.8e88,
			["Image"] = "rbxassetid://8363334711"
		},
		{
			["Name"] = "15th Layer DxD",
			["Capacity"] = 7.77e89,
			["Price"] = 9e89,
			["Image"] = "rbxassetid://8363334201"
		},
		{
			["Name"] = "16th Layer DxD",
			["Capacity"] = 1.1e97,
			["Price"] = 7.99e97,
			["Image"] = "rbxassetid://8363322527"
		},
		{
			["Name"] = "17th Layer DxD",
			["Capacity"] = 3.44e98,
			["Price"] = 4.77e98,
			["Image"] = "rbxassetid://8363338526"
		},
		{
			["Name"] = "18th Layer DxD",
			["Capacity"] = 1.11e100,
			["Price"] = 1.55e100,
			["Image"] = "rbxassetid://8363323179"
		},
		{
			["Name"] = "19th Layer DxD",
			["Capacity"] = 1.69e108,
			["Price"] = 1.49e109,
			["Image"] = "rbxassetid://8363324394"
		},
		{
			["Name"] = "20th Layer DxD",
			["Capacity"] = 5.13e109,
			["Price"] = 4.66e110,
			["Image"] = "rbxassetid://8363340053"
		},
		{
			["Name"] = "??th Layer DxD",
			["Capacity"] = 2.99e112,
			["Price"] = 1.55e112,
			["Image"] = "rbxassetid://8363340497"
		},]]
		{
			["Name"] = "Apophis",
			["Capacity"] = (1 / 0),
			["Price"] = "899 R$",
			["Image"] = "rbxassetid://6109456882",
			["GamePassItem"] = true,
			["GamePassKey"] = "InfiniteSize",
			["GamePassID"] = ClientDataStorage.GamePass.InfiniteSize.Id
		}
	}
	local v5 = {
		{
			["ID"] = 0,
			["Name"] = "Stage 0",
			["Multiplier"] = 1,
			["WalkSpeed"] = 16,
			["Price"] = 0,
			["Image"] = "",
			["Detail"] = ""
		},
		{
			["ID"] = 1,
			["Name"] = "Stage 1",
			["Multiplier"] = 2,
			["WalkSpeed"] = 30,
			["Price"] = 2000000,
			["Image"] = "rbxassetid://3532800259",
			["Detail"] = "Stage 1"
		},
		{
			["ID"] = 2,
			["Name"] = "Stage 2",
			["Multiplier"] = 5,
			["WalkSpeed"] = 50,
			["Price"] = 150000000,
			["Image"] = "rbxassetid://3532800408",
			["Detail"] = "Stage 2"
		},
		{
			["ID"] = 3,
			["Name"] = "Stage 3",
			["Multiplier"] = 19,
			["WalkSpeed"] = 75,
			["Price"] = 5000000000,
			["Image"] = "rbxassetid://3532800545",
			["Detail"] = "Stage 3"
		},
		{
			["ID"] = 4,
			["Name"] = "Stage 4",
			["Multiplier"] = 99,
			["WalkSpeed"] = 100,
			["Price"] = 125000000000,
			["Image"] = "rbxassetid://3532800697",
			["Detail"] = "Stage 4"
		},
		{
			["ID"] = 5,
			["Name"] = "Stage 5",
			["Multiplier"] = 499,
			["WalkSpeed"] = 150,
			["Price"] = 7300000000000,
			["Image"] = "rbxassetid://3829513177",
			["Detail"] = "Stage 5"
		},
		{
			["ID"] = 6,
			["Name"] = "Stage 6",
			["Multiplier"] = 2999,
			["WalkSpeed"] = 200,
			["Price"] = 230000000000000,
			["Image"] = "rbxassetid://3829513938",
			["Detail"] = "Stage 6"
		},
		{
			["ID"] = 7,
			["Name"] = "Stage 7",
			["Multiplier"] = 19000,
			["WalkSpeed"] = 250,
			["Price"] = 6400000000000000,
			["Image"] = "rbxassetid://3936226472",
			["Detail"] = "Stage 7"
		},
		{
			["ID"] = 8,
			["Name"] = "Stage 8",
			["Multiplier"] = 159000,
			["WalkSpeed"] = 300,
			["Price"] = 6.3e17,
			["Image"] = "rbxassetid://3936227799",
			["Detail"] = "Stage 8"
		},
		{
			["ID"] = 9,
			["Name"] = "Stage 9",
			["Multiplier"] = 1990000,
			["WalkSpeed"] = 350,
			["Price"] = 1.5e19,
			["Image"] = "rbxassetid://3936228686",
			["Detail"] = "Stage 9"
		},
		{
			["ID"] = 10,
			["Name"] = "Stage 10",
			["Multiplier"] = 29900000,
			["WalkSpeed"] = 400,
			["Price"] = 3.7e20,
			["Image"] = "rbxassetid://5702418963",
			["Detail"] = "Stage 10"
		},
		{
			["ID"] = 11,
			["Name"] = "Stage 11",
			["Multiplier"] = 599000000,
			["WalkSpeed"] = 450,
			["Price"] = 9e22,
			["Image"] = "rbxassetid://5702417168",
			["Detail"] = "Stage 11"
		},
		{
			["ID"] = 12,
			["Name"] = "Stage 12",
			["Multiplier"] = 14900000000,
			["WalkSpeed"] = 500,
			["Price"] = 2.88e25,
			["Image"] = "rbxassetid://5702415033",
			["Detail"] = "Stage 12"
		},
		{
			["ID"] = 13,
			["Name"] = "Stage 13",
			["Multiplier"] = 449000000000,
			["WalkSpeed"] = 550,
			["Price"] = 1.25e28,
			["Image"] = "rbxassetid://5702422073",
			["Detail"] = "Stage 13"
		},
		{
			["ID"] = 14,
			["Name"] = "Stage 14",
			["Multiplier"] = 15900000000000,
			["WalkSpeed"] = 600,
			["Price"] = 6.09e30,
			["Image"] = "rbxassetid://5702418066",
			["Detail"] = "Stage 14"
		},
		{
			["ID"] = 15,
			["Name"] = "Stage 15",
			["Multiplier"] = 629000000000000,
			["WalkSpeed"] = 650,
			["Price"] = 3.44e33,
			["Image"] = "rbxassetid://5702422687",
			["Detail"] = "Stage 15"
		},
		{
			["ID"] = 16,
			["Name"] = "Stage 16",
			["Multiplier"] = 2.89e16,
			["WalkSpeed"] = 700,
			["Price"] = 255.5e36,
			["Image"] = "rbxassetid://5702420466",
			["Detail"] = "Stage 16"
		},
		{
			["ID"] = 17,
			["Name"] = "Stage 17",
			["Multiplier"] = 1.49e18,
			["WalkSpeed"] = 800,
			["Price"] = 599.4e39,
			["Image"] = "rbxassetid://5702421212",
			["Detail"] = "Stage 17"
		},
		{
			["ID"] = 18,
			["Name"] = "Stage 18",
			["Multiplier"] = 7.79e19,
			["WalkSpeed"] = 900,
			["Price"] = 899.5e42,
			["Image"] = "rbxassetid://5702419662",
			["Detail"] = "Stage 18"
		},
		{
			["ID"] = 19,
			["Name"] = "Stage 19",
			["Multiplier"] = 5.55e21,
			["WalkSpeed"] = 1000,
			["Price"] = 279.9e45,
			["Image"] = "rbxassetid://5702416139",
			["Detail"] = "Stage 19"
		},
		{
			["ID"] = 20,
			["Name"] = "Stage 20",
			["Multiplier"] = 2.79e23,
			["WalkSpeed"] = 1050,
			["Price"] = 1999e49,
			["Image"] = "rbxassetid://6122910947",
			["Detail"] = "Stage 20"
		},
		{
			["ID"] = 21,
			["Name"] = "Stage 21",
			["Multiplier"] = 1.39e25,
			["WalkSpeed"] = 1100,
			["Price"] = 7000e52,
			["Image"] = "rbxassetid://6121960215",
			["Detail"] = "Stage 21"
		},
		{
			["ID"] = 22,
			["Name"] = "Stage 22",
			["Multiplier"] = 6.99e26,
			["WalkSpeed"] = 1200,
			["Price"] = 2960e54,
			["Image"] = "rbxassetid://6121960527",
			["Detail"] = "Stage 22"
		},
		{
			["ID"] = 23,
			["Name"] = "Stage 23",
			["Multiplier"] = 3.49e28,
			["WalkSpeed"] = 1300,
			["Price"] = 1099e57,
			["Image"] = "rbxassetid://6122911431",
			["Detail"] = "Stage 23"
		},
		{
			["ID"] = 24,
			["Name"] = "Stage 24",
			["Multiplier"] = 1.99e30,
			["WalkSpeed"] = 1400,
			["Price"] = 499.999e60,
			["Image"] = "rbxassetid://6121961684",
			["Detail"] = "Stage 24"
		},
		{
			["ID"] = 25,
			["Name"] = "Stage 25",
			["Multiplier"] = 9.99e31,
			["WalkSpeed"] = 1500,
			["Price"] = 14999990e59,
			["Image"] = "rbxassetid://6121965180",
			["Detail"] = "Stage 25"
		},
		--[[{
			["ID"] = 26,
			["Name"] = "Stage 26",
			["Multiplier"] = 5.55e34,
			["WalkSpeed"] = 2000,
			["Price"] = 1.22e67,
			["Image"] = "rbxassetid://8373247365",
			["Detail"] = "Stage 26"
		},
		{
			["ID"] = 27,
			["Name"] = "Stage 27",
			["Multiplier"] = 2.99e38,
			["WalkSpeed"] = 2500,
			["Price"] = 3.45e74,
			["Image"] = "rbxassetid://8374308777",
			["Detail"] = "Stage 27"
		},
		{
			["ID"] = 28,
			["Name"] = "Stage 28",
			["Multiplier"] = 1.99e43,
			["WalkSpeed"] = 3000,
			["Price"] = 7.55e82,
			["Image"] = "rbxassetid://8374586755",
			["Detail"] = "Stage 28"
		},
		{
			["ID"] = 29,
			["Name"] = "Stage 29",
			["Multiplier"] = 9.99e48,
			["WalkSpeed"] = 4000,
			["Price"] = 1.99e92,
			["Image"] = "rbxassetid://8374586755",
			["Detail"] = "Stage 29"
		},
		{
			["ID"] = 30,
			["Name"] = "Stage 30",
			["Multiplier"] = 5.55e55,
			["WalkSpeed"] = 5000,
			["Price"] = 5.55e102,
			["Image"] = "rbxassetid://8373248031",
			["Detail"] = "Stage 30"

		},
		{
			["ID"] = 31,
			["Name"] = "Stage 31",
			["Multiplier"] = 55e61,
			["WalkSpeed"] = 6000,
			["Price"] = 1.33e113,
			["Image"] = "rbxassetid://119103940513813",
			["Detail"] = "Stage 31"
		
		},
		{
			["ID"] = 32,
			["Name"] = "Stage 32",
			["Multiplier"] = 2.35e67,
			["WalkSpeed"] = 7000,
			["Price"] = 2.65e123,
			["Image"] = "rbxassetid://87720014016592",
			["Detail"] = "Stage 32"
		},
		{
			["ID"] = 33,
			["Name"] = "Stage 33",
			["Multiplier"] = 1.649e73,
			["WalkSpeed"] = 8000,
			["Price"] = 8.415e133,
			["Image"] = "rbxassetid://87720014016592",
			["Detail"] = "Stage 33"
			
		}]]
	}
	ClientDataStorage.Stage_Item = v5
	local v6 = {
		["Fist"] = {
			["Name"] = "Fist",
			["WeaponDamageMultiplier"] = 1,
			["WeaponDebounce"] = 0.35,
			["Detail"] = "Punch"
		},
		["Foot"] = {
			["Name"] = "Foot",
			["BootDamageMultiplier"] = 1,
			["BootDebounce"] = 1,
			["Detail"] = "Stomp"
		}
	}
	ClientDataStorage.Weapon_Item = v6
	ClientDataStorage.Image = {
		["ButtonDefault"] = "rbxassetid://3702720695",
		["ButtonHover"] = "rbxassetid://3702721305",
		["ButtonPressed"] = "rbxassetid://3702724340",
		["ItemLock"] = "rbxassetid://3532838436"
	}
	ClientDataStorage.Rank = {
		{
			["Name"] = "Stickman",
			["Muscle"] = 0,
			["Color"] = Color3.fromRGB(220, 255, 62)
		},
		{
			["Name"] = "Skeleton",
			["Muscle"] = 100,
			["Color"] = Color3.fromRGB(0, 148, 50)
		},
		{
			["Name"] = "Skinny",
			["Muscle"] = 500,
			["Color"] = Color3.fromRGB(0, 255, 140)
		},
		{
			["Name"] = "Thin",
			["Muscle"] = 1000,
			["Color"] = Color3.fromRGB(0, 255, 255)
		},
		{
			["Name"] = "Normal",
			["Muscle"] = 5000,
			["Color"] = Color3.fromRGB(0, 255, 217)
		},
		{
			["Name"] = "Decent",
			["Muscle"] = 10000,
			["Color"] = Color3.fromRGB(215, 226, 255)
		},
		{
			["Name"] = "Firm",
			["Muscle"] = 50000,
			["Color"] = Color3.fromRGB(190, 255, 223)
		},
		{
			["Name"] = "Strong",
			["Muscle"] = 100000,
			["Color"] = Color3.fromRGB(0, 255, 238)
		},
		{
			["Name"] = "Muscular",
			["Muscle"] = 500000,
			["Color"] = Color3.fromRGB(253, 245, 0)
		},
		{
			["Name"] = "Buff",
			["Muscle"] = 1000000,
			["Color"] = Color3.fromRGB(255, 191, 0)
		},
		{
			["Name"] = "Hulk",
			["Muscle"] = 50000000,
			["Color"] = Color3.fromRGB(250, 125, 0)
		},
		{
			["Name"] = "Beast",
			["Muscle"] = 1000000000,
			["Color"] = Color3.fromRGB(255, 0, 110)
		},
		{
			["Name"] = "Titan",
			["Muscle"] = 50000000000,
			["Color"] = Color3.fromRGB(255, 0, 0)
		},
		{
			["Name"] = "Kronos",
			["Muscle"] = 1000000000000,
			["Color"] = Color3.fromRGB(27, 42, 53)
		},
		{
			["Name"] = "Mountain",
			["Muscle"] = 50000000000000,
			["Color"] = Color3.fromRGB(255, 255, 0)
		},
		{
			["Name"] = "Mt Everest",
			["Muscle"] = 1000000000000000,
			["Color"] = Color3.fromRGB(0, 255, 255)
		},
		{
			["Name"] = "Unreal",
			["Muscle"] = 1e17,
			["Color"] = Color3.fromRGB(246, 255, 139)
		},
		{
			["Name"] = "Legendary",
			["Muscle"] = 1e19,
			["Color"] = Color3.fromRGB(209, 255, 0)
		},
		{
			["Name"] = "Mythical",
			["Muscle"] = 1e21,
			["Color"] = Color3.fromRGB(255, 0, 255)
		},
		{
			["Name"] = "Invincible",
			["Muscle"] = 1e23,
			["Color"] = Color3.fromRGB(0, 255, 0)
		},
		{
			["Name"] = "Almighty",
			["Muscle"] = 1e33,
			["Color"] = Color3.fromRGB(255, 255, 255)
		},
		{
			["Name"] = "Godly",
			["Muscle"] = 1e49,
			["Color"] = Color3.fromRGB(255, 255, 0)
		},
		{
			["Name"] = "GODHOOD 1",
			["Muscle"] = 1e51,
			["Color"] = Color3.fromRGB(100, 65, 255)
		},
		{
			["Name"] = "GODHOOD 2",
			["Muscle"] = 1e54,
			["Color"] = Color3.fromRGB(187, 255, 0)
		},
		{
			["Name"] = "GODHOOD 3",
			["Muscle"] = 1e56,
			["Color"] = Color3.fromRGB(0, 255, 0)
		},
		{
			["Name"] = "GODHOOD 4",
			["Muscle"] = 1e57,
			["Color"] = Color3.fromRGB(0, 255, 247)
		},
		{
			["Name"] = "GODHOOD 5",
			["Muscle"] = 1e59,
			["Color"] = Color3.fromRGB(17, 0, 255)
		},
		{
			["Name"] = "GODHOOD 6",
			["Muscle"] = 1e62,
			["Color"] = Color3.fromRGB(149, 0, 255)
		},
		{
			["Name"] = "GODHOOD 7",
			["Muscle"] = 1e65,
			["Color"] = Color3.fromRGB(247, 0, 255)
		},
		{
			["Name"] = "GODHOOD 8",
			["Muscle"] = 1e66,
			["Color"] = Color3.fromRGB(255, 0, 132)
		},
		{
			["Name"] = "GODHOOD 9",
			["Muscle"] = 1e67,
			["Color"] = Color3.fromRGB(255, 0, 4)
		},
		{
			["Name"] = "ULTIMATE",
			["Muscle"] = 1e70,
			["Color"] = Color3.fromRGB(255, 255, 255)
		},
		{
			["Name"] = "GREAT KING",
			["Muscle"] = 1e75,
			["Color"] = Color3.fromRGB(200, 200, 200)
		},
		{
			["Name"] = "EMPEROR",
			["Muscle"] = 1e80,
			["Color"] = Color3.fromRGB(150, 150, 150)
		},
		{
			["Name"] = "WORLD KING",
			["Muscle"] = 1e85,
			["Color"] = Color3.fromRGB(125, 125, 125)
		},
		{
			["Name"] = "IMMORTAL",
			["Muscle"] = 1e90,
			["Color"] = Color3.fromRGB(100, 100, 100)
		},
		{
			["Name"] = "EMPYREAN",
			["Muscle"] = 1e95,
			["Color"] = Color3.fromRGB(75, 75, 75)
		},
		{
			["Name"] = "ULTIMATE SUPREME",
			["Muscle"] = 1e100,
			["Color"] = Color3.fromRGB(50, 50, 50)
		},
		{
			["Name"] = "SUPREME KING",
			["Muscle"] = 1e105,
			["Color"] = Color3.fromRGB(25, 25, 25)
		},
		{
			["Name"] = "SUPREME RULER",
			["Muscle"] = 1e110,
			["Color"] = Color3.fromRGB(0, 0, 0)
		}
	}
	ClientDataStorage.DiedTexts = {
		"Try not to mess with someone bigger than youself next time!",
		"There was too much weight on your shoulders!",
		"I bet you didn\'t see that coming",
		"Well, at least you died lifting!",
		"Just another day at the Gym!",
		"You won\'t be forgotten!",
		"You lifted a good life!",
		"Do you even lift bro?",
		"Lift harder next time!",
		"That wasn\'t too bad!",
		"You lift your best!",
		"You lift too hard!",
		"Lift In Peace!",
		"Oh no!",
		"Aww!"
	}
	ClientDataStorage.GuiBtnColor = {
		["Error"] = Color3.fromRGB(255, 26, 26),
		["BuyNow"] = Color3.fromRGB(2, 234, 111),
		["Purchased"] = Color3.fromRGB(2, 234, 111),
		["Owned"] = Color3.fromRGB(85, 255, 0),
		["Equip"] = Color3.fromRGB(0, 255, 255),
		["Equipped"] = Color3.fromRGB(0, 255, 255)
	}
	local Abbrevations = {
		"K",      -- 1e3
		"M",      -- 1e6
		"B",      -- 1e9
		"T",      -- 1e12
		"Qa",     -- 1e15
		"Qi",     -- 1e18
		"Sx",     -- 1e21
		"Sp",     -- 1e24
		"Oc",     -- 1e27
		"No",     -- 1e30
		"Dc",     -- 1e33
		"Ud",     -- 1e36
		"Dd",     -- 1e39
		"Td",     -- 1e42
		"Qad",    -- 1e45
		"Qid",    -- 1e48
		"Sxd",    -- 1e51
		"Spd",    -- 1e54
		"Ocd",    -- 1e57
		"Nod",    -- 1e60
		"Vg",     -- 1e63
		"Uvg",    -- 1e66
		"Dvg",    -- 1e69
		"Tvg",    -- 1e72
		"Qavg",   -- 1e75
		"Qivg",   -- 1e78
		"Sxvg",   -- 1e81
		"Spvg",   -- 1e84
		"Ocvg",   -- 1e87
		"Novg",   -- 1e90
		"Tg",     -- 1e93
		"Utg",    -- 1e96
		"Dtg",    -- 1e99
		"Ttg",    -- 1e102
		"Qatg",   -- 1e105
		"Qitg",   -- 1e108
		"Sxtg",   -- 1e111
		"Sptg",   -- 1e114
		"Octg",   -- 1e117
		"Notg",   -- 1e120
		"Qag",    -- 1e123
		"Uqag",   -- 1e126
		"Dqag",   -- 1e129
		"Tqag",   -- 1e132
		"Qaqag",  -- 1e135
		"Qiqag",  -- 1e138
		"Sxqag",  -- 1e141
		"Spqag",  -- 1e144
		"Ocqag",  -- 1e147
		"Noqag",  -- 1e150
		"Qig",    -- 1e153
		"Uqig",   -- 1e156
		"Dqig",   -- 1e159
		"Tqig",   -- 1e162
		"Qaqig",  -- 1e165
		"Qiqig",  -- 1e168
		"Sxqig",  -- 1e171
		"Spqig",  -- 1e174
		"Ocqig",  -- 1e177
		"Noqig",  -- 1e180
		"Sxg",    -- 1e183
		"Usxg",   -- 1e186
		"Dsxg",   -- 1e189
		"Tsxg",   -- 1e192
		"Qasxg",  -- 1e195
		"Qisxg",  -- 1e198
		"Sxsxg",  -- 1e201
		"Spsxg",  -- 1e204
		"Ocsxg",  -- 1e207
		"Nosxg",  -- 1e210
		"Spg",    -- 1e213
		"Uspg",   -- 1e216
		"Dspg",   -- 1e219
		"Tspg",   -- 1e222
		"Qaspg",  -- 1e225
		"Qispg",  -- 1e228
		"Sxspg",  -- 1e231
		"Spspg",  -- 1e234
		"Ocspg",  -- 1e237
		"Nospg",  -- 1e240
		"Ocg",    -- 1e243
		"Uocg",   -- 1e246
		"Docg",   -- 1e249
		"Tocg",   -- 1e252
		"Qaocg",  -- 1e255
		"Qiocg",  -- 1e258
		"Sxocg",  -- 1e261
		"Spocg",  -- 1e264
		"Ococg",  -- 1e267
		"Noocg",  -- 1e270
		"Nog",    -- 1e273
		"Unog",   -- 1e276
		"Dnog",   -- 1e279
		"Tnog",   -- 1e282
		"Qanog",  -- 1e285
		"Qinog",  -- 1e288
		"Sxnog",  -- 1e291
		"Spnog",  -- 1e294
		"Ocnog",  -- 1e297
		"Nonog",  -- 1e300
		"Ce",     -- 1e303
		"Uce",    -- 1e306
	}

	local infinityWarningCount = 0
	local lastInfinityWarning = 0

	function ClientDataStorage.AddComas(Number: number)
		if Number == nil then
			return "0"
		end

		if type(Number) ~= "number" then
			return "NaN"
		end
		
		if Number == math.huge or Number == -math.huge then
			local now = tick()
			if now - lastInfinityWarning > 1 then
				infinityWarningCount = infinityWarningCount + 1
				lastInfinityWarning = now
			end

			return "∞"
		end

		if Number ~= Number then
			return "NaN"
		end

		if Number < 0 then
			return "-" .. ClientDataStorage.AddComas(math.abs(Number))
		end

		if Number == 0 then
			return "0"
		end

		if Number >= 1e308 then
			return "MAX"
		end

		if Number < 1e3 then
			return tostring(math.floor(Number*100)/100)
		end

		for AbbreviationsAmount = #Abbrevations, 1, -1 do
			local Power = AbbreviationsAmount * 3
			local ScientificNotation = 10 ^ Power

			if Number >= ScientificNotation then
				local ShortenedNumber = Number / ScientificNotation
				local FinalNumber = math.floor(ShortenedNumber * 1000 + 0.5) / 1000
				local FormattedNumber = string.format("%.3f", FinalNumber)
				FormattedNumber = FormattedNumber:gsub("%.?0+$", "")
				return FormattedNumber .. Abbrevations[AbbreviationsAmount]
			end
		end

		return tostring(math.floor(Number + 0.5))
	end
	
function ClientDataStorage.FormatTime(seconds)
	if not seconds or seconds == 0 then return "0s" end
	if seconds == -1 then
		return "Inf"
	end

	local timeUnits = {
		{name = "Year", short = "Y", value = 31536000},
		{name = "Month", short = "M", value = 2592000},
		{name = "Week", short = "W", value = 604800},
		{name = "Day", short = "D", value = 86400},
		{name = "Hour", short = "H", value = 3600},
		{name = "Minute", short = "Min", value = 60},
		{name = "Second", short = "Sec", value = 1}
	}

	local result = {}
	local count = 0

	for i, unit in ipairs(timeUnits) do
		if seconds >= unit.value then
			local amount = math.floor(seconds / unit.value)
			seconds = seconds - (amount * unit.value)

			local unitName
			if count == 0 then
				unitName = amount .. " " .. unit.name
				if amount > 1 then
					unitName = unitName .. "s"
				end
			else
				unitName = amount .. unit.short
			end

			table.insert(result, unitName)
			count = count + 1
			if count >= 2 then break end
		end
	end

	if #result == 0 then
		return "0 Sec"
	end

	return table.concat(result, " ")
end

function ClientDataStorage.FormatV2Time(TotalSeconds)
	if TotalSeconds == -1 then
		return "Inf"
	end
	local Years = math.floor(TotalSeconds / 31557600)
	TotalSeconds = TotalSeconds % 31557600
	local Months = math.floor(TotalSeconds / 2629800)
	TotalSeconds = TotalSeconds % 2629800
	local Weeks = math.floor(TotalSeconds / 604800)
	TotalSeconds = TotalSeconds % 604800
	local Days = math.floor(TotalSeconds / 86400)
	TotalSeconds = TotalSeconds % 86400
	local Hours = math.floor(TotalSeconds / 3600)
	TotalSeconds = TotalSeconds % 3600
	local Minutes = math.floor(TotalSeconds / 60)
	local Seconds = TotalSeconds % 60

	local Parts = {}
	if Years > 0 then table.insert(Parts, string.format("%02i", Years)) end
	if Months > 0 or #Parts > 0 then table.insert(Parts, string.format("%02i", Months)) end
	if Weeks > 0 or #Parts > 0 then table.insert(Parts, string.format("%02i", Weeks)) end
	if Days > 0 or #Parts > 0 then table.insert(Parts, string.format("%02i", Days)) end
	if Hours > 0 or #Parts > 0 then table.insert(Parts, string.format("%02i", Hours)) end
	if Minutes > 0 or #Parts > 0 then table.insert(Parts, string.format("%02i", Minutes)) end
	table.insert(Parts, string.format("%02i", Seconds))

	return table.concat(Parts, ":")
end

	ClientDataStorage.NpcSpawn_Data = {{
		SpawnName = "Angel_1_SpawnPart_1";
		NpcName = "Monster_Angel_1";
		Race = "Angel";
		Health = 100000000;
		WalkSpeed = 20;
		RebirthRate = 5;
		AttackRange = 20;
		AttackValue = 5000000;
		AttackHitRate = 1;
		BloodReward = 10;
	}, {
			SpawnName = "Angel_1_SpawnPart_2";
			NpcName = "Monster_Angel_1";
			Race = "Angel";
			Health = 100000000;
			WalkSpeed = 20;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 5000000;
			AttackHitRate = 1;
			BloodReward = 10;
		}, {
			SpawnName = "Demon_1_SpawnPart_1";
			NpcName = "Monster_Demon_1";
			Race = "Demon";
			Health = 100000000;
			WalkSpeed = 20;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 5000000;
			AttackHitRate = 1;
			BloodReward = 10;
		}, {
			SpawnName = "Demon_1_SpawnPart_2";
			NpcName = "Monster_Demon_1";
			Race = "Demon";
			Health = 100000000;
			WalkSpeed = 20;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 5000000;
			AttackHitRate = 1;
			BloodReward = 10;
		}, {
			SpawnName = "Angel_2_SpawnPart_1";
			NpcName = "Monster_Angel_2";
			Race = "Angel";
			Health = 25000000000000;
			WalkSpeed = 40;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1300000000000;
			AttackHitRate = 1;
			BloodReward = 300;
		}, {
			SpawnName = "Angel_2_SpawnPart_2";
			NpcName = "Monster_Angel_2";
			Race = "Angel";
			Health = 25000000000000;
			WalkSpeed = 40;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1300000000000;
			AttackHitRate = 1;
			BloodReward = 300;
		}, {
			SpawnName = "Demon_2_SpawnPart_1";
			NpcName = "Monster_Demon_2";
			Race = "Demon";
			Health = 25000000000000;
			WalkSpeed = 40;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1300000000000;
			AttackHitRate = 1;
			BloodReward = 300;
		}, {
			SpawnName = "Demon_2_SpawnPart_2";
			NpcName = "Monster_Demon_2";
			Race = "Demon";
			Health = 25000000000000;
			WalkSpeed = 40;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1300000000000;
			AttackHitRate = 1;
			BloodReward = 300;
		}, {
			SpawnName = "Angel_3_SpawnPart_1";
			NpcName = "Monster_Angel_3";
			Race = "Angel";
			Health = 3000000000000000000;
			WalkSpeed = 60;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 155000000000000000;
			AttackHitRate = 1;
			BloodReward = 5000;
		}, {
			SpawnName = "Angel_3_SpawnPart_2";
			NpcName = "Monster_Angel_3";
			Race = "Angel";
			Health = 3000000000000000000;
			WalkSpeed = 60;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 155000000000000000;
			AttackHitRate = 1;
			BloodReward = 5000;
		}, {
			SpawnName = "Demon_3_SpawnPart_1";
			NpcName = "Monster_Demon_3";
			Race = "Demon";
			Health = 3000000000000000000;
			WalkSpeed = 60;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 155000000000000000;
			AttackHitRate = 1;
			BloodReward = 5000;
		}, {
			SpawnName = "Demon_3_SpawnPart_2";
			NpcName = "Monster_Demon_3";
			Race = "Demon";
			Health = 3000000000000000000;
			WalkSpeed = 60;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 155000000000000000;
			AttackHitRate = 1;
			BloodReward = 5000;
		}, {
			SpawnName = "Angel_4_SpawnPart_1";
			NpcName = "Monster_Angel_4";
			Race = "Angel";
			Health = 6e+22;
			WalkSpeed = 80;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 3e+21;
			AttackHitRate = 1;
			BloodReward = 200000;
		}, {
			SpawnName = "Angel_4_SpawnPart_2";
			NpcName = "Monster_Angel_4";
			Race = "Angel";
			Health = 6e+22;
			WalkSpeed = 80;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 3e+21;
			AttackHitRate = 1;
			BloodReward = 200000;
		}, {
			SpawnName = "Demon_4_SpawnPart_1";
			NpcName = "Monster_Demon_4";
			Race = "Demon";
			Health = 6e+22;
			WalkSpeed = 80;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 3e+21;
			AttackHitRate = 1;
			BloodReward = 200000;
		}, {
			SpawnName = "Demon_4_SpawnPart_2";
			NpcName = "Monster_Demon_4";
			Race = "Demon";
			Health = 6e+22;
			WalkSpeed = 80;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 3e+21;
			AttackHitRate = 1;
			BloodReward = 200000;
		}, {
			SpawnName = "Angel_5_SpawnPart_1";
			NpcName = "Monster_Angel_5";
			Race = "Angel";
			Health = 3.3e+26;
			WalkSpeed = 100;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.62e+25;
			AttackHitRate = 1;
			BloodReward = 8000000;
		}, {
			SpawnName = "Angel_5_SpawnPart_2";
			NpcName = "Monster_Angel_5";
			Race = "Angel";
			Health = 3.3e+26;
			WalkSpeed = 100;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.62e+25;
			AttackHitRate = 1;
			BloodReward = 8000000;
		}, {
			SpawnName = "Demon_5_SpawnPart_1";
			NpcName = "Monster_Demon_5";
			Race = "Demon";
			Health = 3.3e+26;
			WalkSpeed = 100;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.62e+25;
			AttackHitRate = 1;
			BloodReward = 8000000;
		}, {
			SpawnName = "Demon_5_SpawnPart_2";
			NpcName = "Monster_Demon_5";
			Race = "Demon";
			Health = 3.3e+26;
			WalkSpeed = 100;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.62e+25;
			AttackHitRate = 1;
			BloodReward = 8000000;
		}, {
			SpawnName = "Angel_6_SpawnPart_1";
			NpcName = "Monster_Angel_6";
			Race = "Angel";
			Health = 2.39e+30;
			WalkSpeed = 150;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.2e+29;
			AttackHitRate = 1;
			BloodReward = 90000000;
		}, {
			SpawnName = "Angel_6_SpawnPart_2";
			NpcName = "Monster_Angel_6";
			Race = "Angel";
			Health = 2.39e+30;
			WalkSpeed = 150;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.2e+29;
			AttackHitRate = 1;
			BloodReward = 90000000;
		}, {
			SpawnName = "Demon_6_SpawnPart_1";
			NpcName = "Monster_Demon_6";
			Race = "Demon";
			Health = 2.39e+30;
			WalkSpeed = 150;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.2e+29;
			AttackHitRate = 1;
			BloodReward = 90000000;
		}, {
			SpawnName = "Demon_6_SpawnPart_2";
			NpcName = "Monster_Demon_6";
			Race = "Demon";
			Health = 2.39e+30;
			WalkSpeed = 150;
			RebirthRate = 5;
			AttackRange = 20;
			AttackValue = 1.2e+29;
			AttackHitRate = 1;
			BloodReward = 90000000;
		}, {
			SpawnName = "Angel_7_SpawnPart_1";
			NpcName = "Monster_Angel_7";
			Race = "Angel";
			Health = 4.4e+34;
			WalkSpeed = 200;
			RebirthRate = 5;
			AttackRange = 25;
			AttackValue = 2.99e+33;
			AttackHitRate = 1;
			BloodReward = 1000000000;
		}, {
			SpawnName = "Angel_7_SpawnPart_2";
			NpcName = "Monster_Angel_7";
			Race = "Angel";
			Health = 4.4e+34;
			WalkSpeed = 200;
			RebirthRate = 5;
			AttackRange = 25;
			AttackValue = 2.99e+33;
			AttackHitRate = 1;
			BloodReward = 1000000000;
		}, {
			SpawnName = "Demon_7_SpawnPart_1";
			NpcName = "Monster_Demon_7";
			Race = "Demon";
			Health = 4.4e+34;
			WalkSpeed = 200;
			RebirthRate = 5;
			AttackRange = 25;
			AttackValue = 2.99e+33;
			AttackHitRate = 1;
			BloodReward = 1000000000;
		}, {
			SpawnName = "Demon_7_SpawnPart_2";
			NpcName = "Monster_Demon_7";
			Race = "Demon";
			Health = 4.4e+34;
			WalkSpeed = 200;
			RebirthRate = 5;
			AttackRange = 25;
			AttackValue = 2.99e+33;
			AttackHitRate = 1;
			BloodReward = 1000000000;
		}, {
			SpawnName = "Angel_8_SpawnPart_1";
			NpcName = "Monster_Angel_8";
			Race = "Angel";
			Health = 4.99e+81;
			WalkSpeed = 250;
			RebirthRate = 5;
			AttackRange = 30;
			AttackValue = 9.99e+80;
			AttackHitRate = 1;
			BloodReward = 30000000000;
		}, {
			SpawnName = "Angel_8_SpawnPart_2";
			NpcName = "Monster_Angel_8";
			Race = "Angel";
			Health = 4.99e+81;
			WalkSpeed = 250;
			RebirthRate = 5;
			AttackRange = 30;
			AttackValue = 9.99e+80;
			AttackHitRate = 1;
			BloodReward = 30000000000;
		}, {
			SpawnName = "Demon_8_SpawnPart_1";
			NpcName = "Monster_Demon_8";
			Race = "Demon";
			Health = 4.99e+81;
			WalkSpeed = 250;
			RebirthRate = 5;
			AttackRange = 30;
			AttackValue = 9.99e+80;
			AttackHitRate = 1;
			BloodReward = 30000000000;
		}, {
			SpawnName = "Demon_8_SpawnPart_2";
			NpcName = "Monster_Demon_8";
			Race = "Demon";
			Health = 4.99e+81;
			WalkSpeed = 250;
			RebirthRate = 5;
			AttackRange = 30;
			AttackValue = 9.99e+80;
			AttackHitRate = 1;
			BloodReward = 30000000000;
		}, {
			SpawnName = "Angel_9_SpawnPart_1";
			NpcName = "Monster_Angel_9";
			Race = "Angel";
			Health = 1.23e+92;
			WalkSpeed = 300;
			RebirthRate = 5;
			AttackRange = 35;
			AttackValue = 2.55e+91;
			AttackHitRate = 1;
			BloodReward = 800000000000;
		}, {
			SpawnName = "Angel_9_SpawnPart_2";
			NpcName = "Monster_Angel_9";
			Race = "Angel";
			Health = 1.23e+92;
			WalkSpeed = 300;
			RebirthRate = 5;
			AttackRange = 35;
			AttackValue = 2.55e+91;
			AttackHitRate = 1;
			BloodReward = 800000000000;
		}, {
			SpawnName = "Demon_9_SpawnPart_1";
			NpcName = "Monster_Demon_9";
			Race = "Demon";
			Health = 1.23e+92;
			WalkSpeed = 300;
			RebirthRate = 5;
			AttackRange = 35;
			AttackValue = 2.55e+91;
			AttackHitRate = 1;
			BloodReward = 800000000000;
		}, {
			SpawnName = "Demon_9_SpawnPart_2";
			NpcName = "Monster_Demon_9";
			Race = "Demon";
			Health = 1.23e+92;
			WalkSpeed = 300;
			RebirthRate = 5;
			AttackRange = 35;
			AttackValue = 2.55e+91;
			AttackHitRate = 1;
			BloodReward = 800000000000;
		}, {
			SpawnName = "Angel_10_SpawnPart_1";
			NpcName = "Monster_Angel_10";
			Race = "Angel";
			Health = 5.25e+102;
			WalkSpeed = 350;
			RebirthRate = 5;
			AttackRange = 40;
			AttackValue = 1.05e+102;
			AttackHitRate = 1;
			BloodReward = 30000000000000;
		}, {
			SpawnName = "Angel_10_SpawnPart_2";
			NpcName = "Monster_Angel_10";
			Race = "Angel";
			Health = 5.25e+102;
			WalkSpeed = 350;
			RebirthRate = 5;
			AttackRange = 40;
			AttackValue = 1.05e+102;
			AttackHitRate = 1;
			BloodReward = 30000000000000;
		}, {
			SpawnName = "Demon_10_SpawnPart_1";
			NpcName = "Monster_Demon_10";
			Race = "Demon";
			Health = 5.25e+102;
			WalkSpeed = 350;
			RebirthRate = 5;
			AttackRange = 40;
			AttackValue = 1.05e+102;
			AttackHitRate = 1;
			BloodReward = 30000000000000;
		}, {
			SpawnName = "Demon_10_SpawnPart_2";
			NpcName = "Monster_Demon_10";
			Race = "Demon";
			Health = 5.25e+102;
			WalkSpeed = 350;
			RebirthRate = 5;
			AttackRange = 40;
			AttackValue = 1.05e+102;
			AttackHitRate = 1;
			BloodReward = 30000000000000;
		}, {
			SpawnName = "Angel_11_SpawnPart_1";
			NpcName = "Monster_Angel_11";
			Race = "Angel";
			Health = 9.99e+108;
			WalkSpeed = 400;
			RebirthRate = 5;
			AttackRange = 45;
			AttackValue = 1.99e+108;
			AttackHitRate = 1;
			BloodReward = 900000000000000;
		}, {
			SpawnName = "Angel_11_SpawnPart_2";
			NpcName = "Monster_Angel_11";
			Race = "Angel";
			Health = 9.99e+108;
			WalkSpeed = 400;
			RebirthRate = 5;
			AttackRange = 45;
			AttackValue = 1.99e+108;
			AttackHitRate = 1;
			BloodReward = 900000000000000;
		}, {
			SpawnName = "Demon_11_SpawnPart_1";
			NpcName = "Monster_Demon_11";
			Race = "Demon";
			Health = 9.99e+108;
			WalkSpeed = 400;
			RebirthRate = 5;
			AttackRange = 45;
			AttackValue = 1.99e+108;
			AttackHitRate = 1;
			BloodReward = 900000000000000;
		}, {
			SpawnName = "Demon_11_SpawnPart_2";
			NpcName = "Monster_Demon_11";
			Race = "Demon";
			Health = 9.99e+108;
			WalkSpeed = 400;
			RebirthRate = 5;
			AttackRange = 45;
			AttackValue = 1.99e+108;
			AttackHitRate = 1;
			BloodReward = 900000000000000;
		}, {
			SpawnName = "Angel_12_SpawnPart_1";
			NpcName = "Monster_Angel_12";
			Race = "Angel";
			Health = 1.55e+120;
			WalkSpeed = 550;
			RebirthRate = 5;
			AttackRange = 55;
			AttackValue = 2.99e+119;
			AttackHitRate = 1;
			BloodReward = 40000000000000000000;
		}, {
			SpawnName = "Demon_12_SpawnPart_1";
			NpcName = "Monster_Demon_12";
			Race = "Demon";
			Health = 1.55e+120;
			WalkSpeed = 550;
			RebirthRate = 5;
			AttackRange = 55;
			AttackValue = 2.99e+119;
			AttackHitRate = 1;
			BloodReward = 40000000000000000000;
		}, {
			SpawnName = "Angel_13_SpawnPart_1";
			NpcName = "Monster_Angel_13";
			Race = "Angel";
			Health = 5.99e+140;
			WalkSpeed = 750;
			RebirthRate = 5;
			AttackRange = 65;
			AttackValue = 1.19e+140;
			AttackHitRate = 1;
			BloodReward = 2e+29;
		}, {
			SpawnName = "Demon_13_SpawnPart_1";
			NpcName = "Monster_Demon_13";
			Race = "Demon";
			Health = 5.99e+140;
			WalkSpeed = 750;
			RebirthRate = 5;
			AttackRange = 65;
			AttackValue = 1.19e+140;
			AttackHitRate = 1;
			BloodReward = 2e+29;
		}, {
			SpawnName = "Angel_14_SpawnPart_1";
			NpcName = "Monster_Angel_14";
			Race = "Angel";
			Health = 7.75e+164;
			WalkSpeed = 1000;
			RebirthRate = 5;
			AttackRange = 80;
			AttackValue = 1.55e+164;
			AttackHitRate = 1;
			BloodReward = 1.25e+39;
		}, {
			SpawnName = "Demon_14_SpawnPart_1";
			NpcName = "Monster_Demon_14";
			Race = "Demon";
			Health = 7.75e+164;
			WalkSpeed = 1000;
			RebirthRate = 5;
			AttackRange = 80;
			AttackValue = 1.55e+164;
			AttackHitRate = 1;
			BloodReward = 1.25e+39;
		}, {
			SpawnName = "Angel_15_SpawnPart_1";
			NpcName = "Monster_Angel_15";
			Race = "Angel";
			Health = 8.25e+209;
			WalkSpeed = 1500;
			RebirthRate = 5;
			AttackRange = 100;
			AttackValue = 1.65e+209;
			AttackHitRate = 1;
			BloodReward = 1e+49;
		}, {
			SpawnName = "Demon_15_SpawnPart_1";
			NpcName = "Monster_Demon_15";
			Race = "Demon";
			Health = 8.25e+209;
			WalkSpeed = 1500;
			RebirthRate = 5;
			AttackRange = 100;
			AttackValue = 1.65e+209;
			AttackHitRate = 1;
			BloodReward = 1e+49;
		}}
	ClientDataStorage.BossSpawn_Data = {{
		ID = 1;
		SpawnName = "Boss_1_SpawnPart";
		NpcName = "Boss_1";
		Health = 10000000000;
		WalkSpeed = 15;
		RebirthRate = 5;
		DistanceTakeDamage = 100;
		AttackRange = 750;
		AttackValue = 500000000;
		AttackHitRate = 1;
		AttackSkillRate = 1;
		BloodReward = 0;
		SkillDrop = "Hercules";
		SkillDropChance = 0.2;
	}, {
			ID = 2;
			SpawnName = "Boss_2_SpawnPart";
			NpcName = "Boss_2";
			Health = 570000000000000;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 250;
			AttackValue = 29500000000000;
			AttackHitRate = 1;
			AttackSkillRate = 1;
			BloodReward = 0;
			SkillDrop = "Ares";
			SkillDropChance = 0.1;
		}, {
			ID = 3;
			SpawnName = "Boss_3_SpawnPart";
			NpcName = "Boss_3";
			Health = 99800000000000000000;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 300;
			AttackValue = 5190000000000000000;
			AttackHitRate = 1;
			AttackSkillRate = 1;
			BloodReward = 0;
			SkillDrop = "Poseidon";
			SkillDropChance = 0.05;
		}, {
			ID = 4;
			SpawnName = "Boss_4_SpawnPart";
			NpcName = "Boss_4";
			Health = 5.1e+23;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 300;
			AttackValue = 2.655e+22;
			AttackHitRate = 1;
			AttackSkillRate = 1;
			BloodReward = 0;
			SkillDrop = "Hades";
			SkillDropChance = 0.02;
		}, {
			ID = 5;
			SpawnName = "Boss_5_SpawnPart";
			NpcName = "Boss_5";
			Health = 2.85e+27;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 350;
			AttackValue = 1.725e+26;
			AttackHitRate = 1;
			AttackSkillRate = 1;
			BloodReward = 0;
			SkillDrop = "Athena";
			SkillDropChance = 0.01;
		}, {
			ID = 6;
			SpawnName = "Boss_6_SpawnPart";
			NpcName = "Boss_6";
			Health = 3.18e+31;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 400;
			AttackValue = 1.89e+30;
			AttackHitRate = 1;
			AttackSkillRate = 1;
			BloodReward = 0;
			SkillDrop = "Zeus";
			SkillDropChance = 0.005;
		}, {
			ID = 7;
			SpawnName = "Boss_7_SpawnPart";
			NpcName = "Boss_7";
			Health = 9.95e+35;
			WalkSpeed = 15;
			RebirthRate = 5;
			DistanceTakeDamage = 100;
			AttackRange = 450;
			AttackValue = 5.975e+34;
			AttackHitRate = 1;
			AttackSkillRate = 2;
			BloodReward = 0;
			SkillDrop = "Cronus";
			SkillDropChance = 0.001;
		}}
	ClientDataStorage.BloodRank = {
		[0] = {
			["Name"] = "Commoner",
			["RequireBlood"] = 0,
			["Multiplier"] = 1
		},
		[1] = {
			["Name"] = "Sergeant",
			["RequireBlood"] = 1000,
			["Multiplier"] = 5
		},
		[2] = {
			["Name"] = "Lieutenant",
			["RequireBlood"] = 50000,
			["Multiplier"] = 30
		},
		[3] = {
			["Name"] = "Knight",
			["RequireBlood"] = 2000000,
			["Multiplier"] = 200
		},
		[4] = {
			["Name"] = "Baron",
			["RequireBlood"] = 300000000,
			["Multiplier"] = 1700
		},
		[5] = {
			["Name"] = "Count",
			["RequireBlood"] = 20000000000,
			["Multiplier"] = 15000
		},
		[6] = {
			["Name"] = "Marquis",
			["RequireBlood"] = 400000000000,
			["Multiplier"] = 200000
		},
		[7] = {
			["Name"] = "Grand Duke",
			["RequireBlood"] = 10000000000000,
			["Multiplier"] = 5000000
		},
		[8] = {
			["Name"] = "Archduke",
			["RequireBlood"] = 600000000000000,
			["Multiplier"] = 100000000
		},
		[9] = {
			["Name"] = "Demi Deity",
			["RequireBlood"] = 3e16,
			["Multiplier"] = 3000000000
		},
		[10] = {
			["Name"] = "Elite Deity",
			["RequireBlood"] = 2e18,
			["Multiplier"] = 80000000000
		},
		[11] = {
			["Name"] = "Mythic Deity",
			["RequireBlood"] = 9e19,
			["Multiplier"] = 2000000000000
		},
		[12] = {
			["Name"] = "Demi-God",
			["RequireBlood"] = 1e25,
			["Multiplier"] = 9.99e20
		},
		[13] = {
			["Name"] = "True God",
			["RequireBlood"] = 1e35,
			["Multiplier"] = 9.99e30
		},
		[14] = {
			["Name"] = "Great Divinity",
			["RequireBlood"] = 1e45,
			["Multiplier"] = 9.99e40
		},
		[15] = {
			["Name"] = "Supreme Divinity",
			["RequireBlood"] = 1e55,
			["Multiplier"] = 9.99e55
		}
	}
	ClientDataStorage.BossSkill = {{
		Name = "Hercules";
		Multiplier = 1.25;
		Range = 150;
	}, {
			Name = "Ares";
			Multiplier = 1.5;
			Range = 150;
		}, {
			Name = "Poseidon";
			Multiplier = 3;
			Range = 150;
		}, {
			Name = "Hades";
			Multiplier = 8;
			Range = 150;
		}, {
			Name = "Athena";
			Multiplier = 2;
			Range = 150;
		}, {
			Name = "Zeus";
			Multiplier = 2.5;
			Range = 150;
		}, {
			Name = "Cronus";
			Multiplier = 1;
			Range = 150;
		}}

	ClientDataStorage.CustomStage = {
		[-44] = {
			Name = "Galaxy Christmas",
			Boost = 1.5,
			Dmg = 2,
			Price = 299,
			ProductId = 3534342893,
			Description = "dildo",
			CanBuy = true
		};
	}

	ClientDataStorage.AdminAbuseAnims = {
		["BigBoySpawn"] = 127001728651361,
		["BigBoyIdle"] = 125794239352095,
		["BigBoyRP"] = 102854931367166,
		["BigBoyLP"] = 74620248201501,
		["BigBoyDP"] = 101933558880820,
		["BigBoyRemove"] = 76504905186622
		
		
}

	return ClientDataStorage