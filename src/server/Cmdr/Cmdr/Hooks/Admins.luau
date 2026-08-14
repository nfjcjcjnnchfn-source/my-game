local ADMINS = {
	[3895570696] = true,
	[1402932912] = true,
	[8155043955] = true,
	[1400408407] = true
}

return function(registry)
	registry:RegisterHook("BeforeRun", function(context)
		if context.Group == "DefaultAdmin" and not ADMINS[context.Executor.UserId] then
			return "You don't have permission to run this command"
		end
	end)
end