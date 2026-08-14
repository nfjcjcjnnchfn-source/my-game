return {
	Name = "resetstats";
	Aliases = {"rstats"};
	Description = "resets stats for player.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "players";
			Name = "plr";
			Description = "player for reset.";
		}
	};
}