return {
	Name = "setval";
	Aliases = {"sval"};
	Description = "sets any value in data";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "players";
			Name = "plr";
			Description = "player for reset.";
		},
		{
			Type = "string";
			Name = "parent";
			Description = "parent in data.";
		},
		{
			Type = "string";
			Name = "key";
			Description = "key";
		},
		{
			Type = "string";
			Name = "value";
			Description = "value";
		}
	};
}