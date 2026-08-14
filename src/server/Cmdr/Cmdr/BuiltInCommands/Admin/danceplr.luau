return {
	Name = "dance";
	Aliases = {"dnc"};
	Description = "Starts dance for player.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "player";
			Name = "dancing plr";
			Description = "Player to start dance.";
		},
		{
			Type = "number";
			Name = "Dance ID";
			Description = "Any animation id.";
		},
		{
			Type = "number";
			Name = "Time";
			Description = "time. 0 - one time. 1, 2 ... inf - secounds";
		}
	};
}