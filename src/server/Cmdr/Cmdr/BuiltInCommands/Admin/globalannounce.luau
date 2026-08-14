return {
	Name = "globalannounce";
	Aliases = {"glbann", "gba"};
	Description = "Makes a global announcement.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "string";
			Name = "text";
			Description = "The announcement text.";
		},
		{
			Type = "color3";
			Name = "color";
			Description = "The announcement color.";
		},
	};
}