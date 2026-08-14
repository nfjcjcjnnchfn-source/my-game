local FameManager = {};

FameManager.NeutralData = {
	Need = 0,
	Reward = -3,
	Title = "Neutral",
	Color = Color3.fromRGB(255, 255, 255),
	StrokeColor = Color3.fromRGB(255, 255, 255)
};

FameManager.GoodList = {
	{
		Need = 1,
		Reward = -10,
		Title = "Nice Guy",
		Color = Color3.fromRGB(0, 200, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 50,
		Reward = -20,
		Title = "Bodyguard",
		Color = Color3.fromRGB(111, 255, 0),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 250,
		Reward = -50,
		Title = "Protector",
		Color = Color3.fromRGB(255, 207, 17),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 1e3,
		Reward = -100,
		Title = "Guardian",
		Color = Color3.fromRGB(255, 42, 244),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 2e3,
		Reward = -200,
		Title = "Superhero",
		Color = Color3.fromRGB(85, 150, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 5e3,
		Reward = -500,
		Title = "Saint",
		Color = Color3.fromRGB(137, 58, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 10e3,
		Reward = -1e3,
		Title = "Angelic",
		Color = Color3.fromRGB(151, 151, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 20e3,
		Reward = -2e3,
		Title = "Vanquisher",
		Color = Color3.fromRGB(140, 245, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 50e3,
		Reward = -5e3,
		Title = "Savior",
		Color = Color3.fromRGB(255, 201, 5),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 100e3,
		Reward = -10e3,
		Title = "The Watcher",
		Color = Color3.fromRGB(17, 0, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 200e3,
		Reward = -20e3,
		Title = "Keeper of Light",
		Color = Color3.fromRGB(77, 255, 0),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 500e3,
		Reward = -50e3,
		Title = "Peacemaker",
		Color = Color3.fromRGB(38, 0, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 1e6,
		Reward = -100e3,
		Title = "Invulnerable",
		Color = Color3.fromRGB(128, 0, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 2e6,
		Reward = -200e3,
		Title = "Onirjis",
		Color = Color3.fromRGB(60, 86, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 5e6,
		Reward = -500e3,
		Title = "Arch-Angel",
		Color = Color3.fromRGB(255, 183, 0),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 10e6,
		Reward = -1e6,
		Title = "Paladin",
		Color = Color3.fromRGB(83, 83, 83),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 20e6,
		Reward = -2e6,
		Title = "Demigod",
		Color = Color3.fromRGB(183, 0, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 50e6,
		Reward = -5e6,
		Title = "Deity",
		Color = Color3.fromRGB(255, 225, 55),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 100e6,
		Reward = -10e6,
		Title = "Heavenly",
		Color = Color3.fromRGB(60, 102, 255),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	};
	{
		Need = 200e6,
		Reward = -20e6,
		Title = "Emperor",
		Color = Color3.fromRGB(252, 255, 69),
		StrokeColor = Color3.fromRGB(255, 255, 255)
	}
};

FameManager.BadList = {
	{
		Need = -1,
		Reward = 10,
		Title = "Bully",
		Color = Color3.fromRGB(255, 64, 0),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -50,
		Reward = 20,
		Title = "Jerk",
		Color = Color3.fromRGB(0, 200, 255),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -250,
		Reward = 50,
		Title = "Thug",
		Color = Color3.fromRGB(81, 255, 0),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -1000,
		Reward = 100,
		Title = "Criminal",
		Color = Color3.fromRGB(255, 0, 4),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -2e3,
		Reward = 200,
		Title = "Godfather",
		Color = Color3.fromRGB(125, 0, 2),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -5e3,
		Reward = 500,
		Title = "Corrupted",
		Color = Color3.fromRGB(0, 143, 179),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -10e3,
		Reward = 1e3,
		Title = "Hunter",
		Color = Color3.fromRGB(158, 22, 12),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -20e3,
		Reward = 2e3,
		Title = "Tyrant",
		Color = Color3.fromRGB(255, 191, 0),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -50e3,
		Reward = 5e3,
		Title = "Cursebreaker",
		Color = Color3.fromRGB(169, 30, 255),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -100e3,
		Reward = 10e3,
		Title = "Sinister",
		Color = Color3.fromRGB(102, 255, 0),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -200e3,
		Reward = 20e3,
		Title = "Satan",
		Color = Color3.fromRGB(86, 86, 86),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -500e3,
		Reward = 50e3,
		Title = "Bloodthirsty",
		Color = Color3.fromRGB(255, 23, 6),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -1e6,
		Reward = 100e3,
		Title = "Arch-Demon",
		Color = Color3.fromRGB(79, 9, 159),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -2e6,
		Reward = 200e3,
		Title = "Asmodeus",
		Color = Color3.fromRGB(204, 0, 255),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -5e6,
		Reward = 500e3,
		Title = "The Devil",
		Color = Color3.fromRGB(255, 33, 55),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -10e6,
		Reward = 1e6,
		Title = "Undying",
		Color = Color3.fromRGB(10, 64, 163),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -20e6,
		Reward = 2e6,
		Title = "Warlord",
		Color = Color3.fromRGB(255, 193, 69),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -50e6,
		Reward = 5e6,
		Title = "Chaos King",
		Color = Color3.fromRGB(189, 23, 255),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -100e6,
		Reward = 10e6,
		Title = "Berserker",
		Color = Color3.fromRGB(113, 113, 113),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
	{
		Need = -200e6,
		Reward = 20e6,
		Title = "Nightmare",
		Color = Color3.fromRGB(131, 0, 2),
		StrokeColor = Color3.fromRGB(0, 0, 0)
	};
};

return FameManager;