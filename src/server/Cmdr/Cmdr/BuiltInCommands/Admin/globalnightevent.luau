return {
	Name = "globalnightevent";
	Aliases = {"glbnghtevnet"};
	Description = "Makes a global night event.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "number";
			Name = "time";
			Description = "Event duration.";
		},
		{
			Type = "string";
			Name = "boosting type";
			Description = "Muscle or Coins.";
		},
		{
			Type = "number";
			Name = "boost";
			Description = "Boost.";
		},
	};
}