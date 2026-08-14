return {
	Name = "setgp";
	Aliases = {"sgp"};
	Description = "set's gamepass.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "players";
			Name = "plr";
			Description = "reciver.";
		},
		{
			Type = "string";
			Name = "gp name";
			Description = "gamepass.";
		},
		{
			Type = "boolean";
			Name = "gp enabled";
			Description = "boolean enabling state.";
		}
	};
}